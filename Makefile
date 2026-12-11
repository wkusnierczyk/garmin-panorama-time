# Panorama Time's build, adapted from Heartrate Time's and Matrix Time's. make help lists the
# targets and the variables.
#
# CIQ_HOME and SDK_BIN are macOS defaults read from the SDK manager's own pointer, so they
# follow whichever SDK is selected there and no version is written down here; on Linux (CI), or
# for a pinned SDK, pass SDK_BIN=/path/to/sdk/bin.
## The SDK manager's directory: SDK_BIN's default, and the devices sideload knows
CIQ_HOME ?= $(HOME)/Library/Application Support/Garmin/ConnectIQ
# Trailing slashes are stripped in the shell: make's own text functions split on whitespace,
# which the macOS path contains.
## The Connect IQ SDK's bin directory, for every target that runs the SDK locally
SDK_BIN  ?= $(shell sed -e 's:/*$$::' "$(CIQ_HOME)/current-sdk.cfg" 2>/dev/null)/bin
# Beside the main checkout, resolved through git's common directory, which is the main
# checkout's .git from any worktree, where a plain ../ would point inside the repository.
MAIN_CHECKOUT := $(shell d=$$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && dirname "$$d")
## The developer key every local build signs with
DEV_KEY  ?= $(if $(MAIN_CHECKOUT),$(MAIN_CHECKOUT),.)/../garmin-keys/developer_key
## The product to build for, one of the manifest's
DEVICE   ?= epix2pro47mm

# Which edition. It picks the jungle, the manifest (and so the application id) and the output
# name, so that none overwrites another. The development build is the default: a slip never
# builds a store edition. From the command line only: an EDITION exported in the shell would
# otherwise silently build another app.
## dev, the development build, lite, the free edition, or premium, the paid one
EDITION ?= dev
ifneq ($(findstring environment,$(origin EDITION)),)
  override EDITION := dev
endif
ifeq ($(EDITION),lite)
  MANIFEST := manifest.xml
  APP := PanoramaTime
else ifeq ($(EDITION),premium)
  MANIFEST := manifest-premium.xml
  APP := PanoramaTimePremium
else ifeq ($(EDITION),dev)
  MANIFEST := manifest-dev.xml
  APP := PanoramaTimeDev
else
  $(error EDITION must be lite, premium or dev, not "$(EDITION)")
endif
# The edition's jungle comes last, always: it appends its exclusions (monkey.jungle).
JUNGLES := monkey.jungle;$(EDITION).jungle
OUTPUT  := $(APP).prg
## 1 builds a release .prg, as export does: no debug information, comparable byte for byte
RELEASE ?=
# Held in a variable so that make -n does not run the sub-make.
SUBMAKE := $(MAKE)

# The edition's version, read from its manifest, the one record of it: MAJOR.MINOR.PATCH from
# exactly one <iq:application> tag, or nothing, which every build refuses.
override APP_VERSION = $(shell tr '\n\r\t' '   ' < "$(MANIFEST)" \
  | grep -oE '<iq:application[[:space:]][^>]*>' \
  | awk '{ tag = $$0 } END { if (NR == 1) print tag }' \
  | sed -nE 's/.*[[:space:]]version="((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))".*/\1/p')
## The directory export writes the bundle to
EXPORT_DIR ?= export
EXPORT = $(EXPORT_DIR)/$(APP)-$(APP_VERSION).iq
# monkeyc names the .prg files inside a bundle after the bundle, so it is built as <app>.iq
# here and renamed after.
EXPORT_STAGE = $(EXPORT_DIR)/.stage/$(APP)
# From the command line only, like EDITION: VERSION is a likely name for an environment
# variable.
## The release check-release checks: x.y.z, without the tag's v
VERSION ?=
ifneq ($(findstring environment,$(origin VERSION)),)
  override VERSION :=
endif

# The About page shows the version installed on the watch and the commit it was built from, and
# an app can read neither for itself. So every build first writes both into a string resource,
# which the edition's jungle puts after the fallbacks in resources/strings. The commit, not the
# day, so that a build is a function of its commit: the first seven hex digits of HEAD, with
# -dirty after it when the tree differs. safe.directory because CI's container jobs run as
# another user than the checkout's owner.
#
# APP_COMMIT can be given on the command line, so recipes read it from the environment and check
# its shape with case, which matches the whole value. The stamp is written beside its place and
# renamed into it, so that parallel recipes never compile a half-written one.
STAMP := $(EDITION)/resources-stamp/strings/stamp.xml
GIT := git -c safe.directory="$(CURDIR)"
APP_COMMIT := $(shell commit=$$($(GIT) rev-parse HEAD 2>/dev/null | cut -c1-7); \
  test -z "$$commit" || { test -z "$$($(GIT) status --porcelain 2>/dev/null)" && echo "$$commit" || \
  echo "$$commit-dirty"; })
export APP_COMMIT
# Spelt out: a range such as [a-f] matches capitals too in some locales, macOS's among them.
HEXDIGIT := [0123456789abcdef]
HEX := $(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)
define stamp
@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
@test -n "$$APP_COMMIT" || { echo "No git commit to stamp into the About page: build from a git checkout."; exit 1; }
@case "$$APP_COMMIT" in $(HEX) | $(HEX)-dirty) ;; *) \
  echo "APP_COMMIT must be seven hex digits, with -dirty or not, not \"$$APP_COMMIT\"."; exit 1 ;; esac
@mkdir -p $(dir $(STAMP)) && printf '%s\n' \
  '<!-- Written by make before every build; see STAMP in the Makefile. -->' \
  '<resources>' \
  '    <string id="AppVersion">$(APP_VERSION)</string>' \
  "    <string id=\"AppCommit\">$$APP_COMMIT</string>" \
  '</resources>' > $(STAMP).$$$$ && mv -f $(STAMP).$$$$ $(STAMP)
endef

MONKEYC   = "$(SDK_BIN)/monkeyc"
MONKEYDO  = "$(SDK_BIN)/monkeydo"
CONNECTIQ = "$(SDK_BIN)/connectiq"

# Checked in the recipes, not at parse time, so clean, check and help work without an SDK.
define require_sdk
@test -x "$(SDK_BIN)/monkeyc" || { \
  echo "Connect IQ SDK not found at \"$(SDK_BIN)\"."; \
  echo "Open the SDK manager and select an SDK, or override:"; \
  echo "  make $@ SDK_BIN=/path/to/sdk/bin"; \
  exit 1; }
endef

define require_key
@test -f "$(DEV_KEY)" || { \
  echo "No developer key at \"$(DEV_KEY)\"."; \
  echo "Pass its path:  make $@ DEV_KEY=/path/to/developer_key"; \
  exit 1; }
endef

# -w: warn, -y: private key, -d: device, -f: jungle files, -o: output. export packages every
# product in the manifest (-e, no -d) and strips debug information (-r).
BUILD_FLAGS  := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" $(if $(RELEASE),-r,)
TEST_FLAGS   := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)" --unit-test
EXPORT_FLAGS := -e -r -w -y "$(DEV_KEY)" -f "$(JUNGLES)"

.PHONY: all build sim run test sideload export fonts font-sources check-fonts terrain check-terrain icons check-icons \
        licence check-licence check-settings check check-manifests check-lite check-release test-release test-sideload \
        check-ttf2bmp check-garmin-font-scaler check-garmin-graphics-generator clean help check-help

## The default: build [DEVICE EDITION DEV_KEY]
all: build

## Build the .prg for DEVICE and EDITION [DEVICE EDITION DEV_KEY RELEASE]
build:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Building $(EDITION) for $(DEVICE)..."
	@$(MONKEYC) $(BUILD_FLAGS) -o $(OUTPUT)
	@echo "Build complete: $(OUTPUT)"

# The simulator is shared with other sessions: one that answers is used, whoever started it;
# one is started only when none answers; none is ever stopped here (tools/sim.sh).
## Start the simulator unless one answers on ports 1234 to 1238
sim:
	$(require_sdk)
	@tools/sim.sh start $(CONNECTIQ)

## Build and load into the simulator (stays attached; Ctrl-C to stop) [DEVICE EDITION DEV_KEY]
run: build sim
	@$(MONKEYDO) $(OUTPUT) $(DEVICE)

# monkeydo exits 1 whether the suite passes or fails, so its status carries nothing: the summary
# line in the first column, "PASSED (passed=N, ...)", is the signal. The output is streamed
# through tee, so a slow run shows where it is. One edition at a time: there is one simulator.
## Run the (:test) functions in the simulator [DEVICE EDITION DEV_KEY]
test:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Running the $(EDITION) unit tests on $(DEVICE)..."
	@mkdir -p gen
	@$(MONKEYC) $(TEST_FLAGS) -o test_build.prg
	@$(SUBMAKE) --no-print-directory sim
	@$(MONKEYDO) test_build.prg $(DEVICE) -t 2>&1 | tee gen/test.log; \
	  grep -qE '^PASSED \(' gen/test.log || { echo "Unit tests did not report PASSED."; exit 1; }

# make sideload does not give up on a watch that is slow to show up: one just plugged in or
# restarted can take tens of seconds to offer MTP, and the first access can fail.
## Seconds sideload waits for a watch to appear
WAIT    ?= 300
## Seconds between sideload's looks for a watch
EVERY   ?= 5
## Attempts at detecting the watch, and at installing
TRIES   ?= 6
## Seconds before the second attempt, doubled each time
BACKOFF ?= 5

# The device is read off the watch rather than assumed: a .prg built for another product
# installs without complaint and fails once the watch runs it. An explicit DEVICE must be the
# watch identified, or, if the watch answers but cannot be identified, is built for as asked.
## Build for the connected watch, or for DEVICE if it cannot be identified, and copy it over USB, retrying with backoff; for the development build, also create its log file (MTP; brew install libmtp) [DEVICE EDITION DEV_KEY WAIT EVERY TRIES BACKOFF CIQ_HOME]
sideload:
	$(require_sdk)
	$(require_key)
	@tools/sideload.sh wait "$(WAIT)" "$(EVERY)" || exit 1
	@n=1; gap=$(BACKOFF); asked=; test "$(origin DEVICE)" = file || asked="$(DEVICE)"; \
	while :; do \
	  watch=$$(CIQ_HOME="$(CIQ_HOME)" tools/sideload.sh detect) && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  if [ $$rc -ne 2 ] && [ -n "$$asked" ]; then watch=; break; fi; \
	  test $$n -lt $(TRIES) || { echo "The watch did not answer after $(TRIES) attempts."; exit 1; }; \
	  echo "Detect attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	if [ -z "$$watch" ]; then \
	  watch=$$asked; \
	  echo "Building for DEVICE=$$watch as asked; the watch could not confirm it."; \
	elif [ -n "$$asked" ] && [ "$$watch" != "$$asked" ]; then \
	  echo "DEVICE=$$asked was asked for, but the watch is a $$watch."; \
	  echo "A .prg built for another product fails on the watch, not at install time,"; \
	  echo "so this is refused. Drop DEVICE to build for the watch."; \
	  exit 1; \
	else \
	  echo "Watch detected: $$watch"; \
	fi; \
	grep -q '<iq:product id="'"$$watch"'"/>' $(MANIFEST) || { echo "$(MANIFEST) does not list $$watch."; exit 1; }; \
	$(SUBMAKE) --no-print-directory build DEVICE=$$watch || exit 1; \
	n=1; gap=$(BACKOFF); \
	until tools/sideload.sh install $(OUTPUT); do \
	  test $$n -lt $(TRIES) || { echo "Install failed after $(TRIES) attempts."; exit 1; }; \
	  echo "Install attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	test "$(EDITION)" = dev || exit 0; \
	n=1; gap=$(BACKOFF); \
	while :; do \
	  tools/sideload.sh log "$(APP).TXT" && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  test $$rc -eq 2 || { echo "$(OUTPUT) is installed, but its log file was not created (above)."; exit 1; }; \
	  test $$n -lt $(TRIES) || { \
	    echo "$(OUTPUT) is installed, but the watch did not answer for its log file after $(TRIES) attempts."; exit 1; }; \
	  echo "Log attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done

# The store bundle: one signed .iq with a .prg for every product the manifest names. The old
# bundle is deleted before the build, so a failed one cannot leave it at the path an upload is
# taken from. monkeyc's exit status crosses the pipe as a sentinel awk exits with.
EXPORT_STATUS := __monkeyc_status__:

## Build the signed .iq store bundle for EDITION, lite or premium [EDITION DEV_KEY EXPORT_DIR]
export:
	@test "$(EDITION)" != dev || { \
	  echo "Name a store edition:  make export EDITION=lite  or  make export EDITION=premium"; exit 1; }
	@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(MANIFEST)."; exit 1; }
	@python3 tools/check-manifests.py >/dev/null || { \
	  echo "The manifests fail make check-manifests: run it for the details."; exit 1; }
	$(require_sdk)
	$(require_key)
	$(stamp)
	@rm -f "$(EXPORT)"
	@echo "Exporting $(EXPORT) for every product in $(MANIFEST)..."
	@rm -rf "$(EXPORT_STAGE)" && mkdir -p "$(EXPORT_STAGE)"
	@{ $(MONKEYC) $(EXPORT_FLAGS) -o "$(EXPORT_STAGE)/$(APP).iq"; echo "$(EXPORT_STATUS)$$?"; } | awk -v s='$(EXPORT_STATUS)' '\
	  (i = index($$0, s)) > 0 { if (i > 1) print substr($$0, 1, i - 1); \
	    status = substr($$0, i + length(s)); fflush(); next } \
	  { print; fflush() } \
	  END { exit status + 0 }'
	@mv "$(EXPORT_STAGE)/$(APP).iq" "$(EXPORT)"
	@echo "Export complete: $(EXPORT)"

# The font tools: ttf2bmp turns a TTF into bitmap fonts, garmin-font-scaler drives it once per
# resolution. Neither comes with the SDK; docs/fonts.md says where they come from.
TTF2BMP_VERSION := 0.3.0
FONT_SCALER_VERSION := 0.3.0
# Exits 1 when $(1)'s version, MAJOR.MINOR.PATCH, is below $(2)'s, or is not one.
version_at_least = awk -v have="$(1)" -v need="$(2)" 'BEGIN { \
  if (have !~ /^[0-9]+\.[0-9]+\.[0-9]+$$/) exit 1; split(have, h, "."); split(need, n, "."); \
  for (i = 1; i <= 3; i++) { if (h[i] + 0 != n[i] + 0) exit (h[i] + 0 < n[i] + 0) } }'
# $(1) the command, $(2) its lowest version.
define require_tool
@have=$$($(1) --version 2>/dev/null | head -n 1 | sed -nE 's/.*[ v]([0-9]+\.[0-9]+\.[0-9]+).*/\1/p'); \
  $(call version_at_least,$$have,$(2)) || { \
  echo "make $@ needs $(1) $(2) or newer on PATH; found $${have:-none} (docs/fonts.md)."; exit 1; }
endef

## Check that PATH has ttf2bmp, new enough for the fonts
check-ttf2bmp:
	$(call require_tool,ttf2bmp,$(TTF2BMP_VERSION))
	@echo "$$(ttf2bmp --version | head -n 1) at $$(command -v ttf2bmp)."

## Check that PATH has garmin-font-scaler, new enough for the fonts
check-garmin-font-scaler:
	$(call require_tool,garmin-font-scaler,$(FONT_SCALER_VERSION))
	@echo "$$(garmin-font-scaler --version) at $$(command -v garmin-font-scaler)."

# The typefaces, from Google Fonts at a pinned commit, each held to its SHA-256.
GOOGLE_FONTS_COMMIT := 0971bed9ebd93c249db44ee5a31ec097da47fe24
GOOGLE_FONTS_URL := https://raw.githubusercontent.com/google/fonts/$(GOOGLE_FONTS_COMMIT)/ufl
# <directory>/<file>:<SHA-256>
TYPEFACES := \
  ubuntu/Ubuntu-Bold.ttf:679b5c1e09cab3156bb8ef529735f9382bf31ca7ac737382ab959297f8d82ad4 \
  ubuntu/Ubuntu-Medium.ttf:3cd952b8b52581e48a8fa95b31c8829c2baa41b635042a69587d57f98092961e \
  ubuntu/Ubuntu-Regular.ttf:3128df86a31805618436d0ae5651ba4285d0c9de0a39057d025f64ee33bceb64 \
  ubuntumono/UbuntuMono-Regular.ttf:b35dd9d2131d5d83a9b87fe9ad22c6288fa3d17688d43302c14da29812417d63
# Where font-sources downloads to and fonts links from. Gitignored, and left in place.
FONT_STAGE := .fonts-stage

## Download the typefaces and their licence again, at the pinned commit
font-sources:
	@mkdir -p $(FONT_STAGE)/download
	@for entry in $(TYPEFACES); do \
	  path=$${entry%%:*}; file=$(FONT_STAGE)/download/$${path##*/}; \
	  curl -fsSL -o "$$file" "$(GOOGLE_FONTS_URL)/$$path" || { echo "Download of $$path failed."; exit 1; }; \
	  got=$$(openssl dgst -sha256 "$$file" | sed 's/.* //'); \
	  test "$$got" = "$${entry##*:}" || { echo "$$path has SHA-256 $$got, not the pinned one."; exit 1; }; \
	  mv -f "$$file" resources/fonts/; \
	done
	@curl -fsSL -o resources/fonts/UFL-Ubuntu.txt "$(GOOGLE_FONTS_URL)/ubuntu/LICENCE.txt"
	@echo "The typefaces and their licence are Google Fonts' at $(GOOGLE_FONTS_COMMIT)."

# garmin-font-scaler writes every resources-<family>/fonts/ from a configuration directory, and
# fonts.md. The bitmaps are named after the typeface file it is given, and the licence asks that
# they be named "derivative" (docs/fonts.md): so it is given a staging directory with links of
# that name to the typefaces, Ubuntu-Bold.ttf as UbuntuDerivativePanorama-Bold.ttf. It does not
# refresh resources/fonts/'s own bitmaps, so those are copied from the reference resolution's;
# docs/fonts.md's table is copied from fonts.md. Bitmaps of a size no longer used stay behind:
# check-fonts names them, to be deleted by hand.
## Regenerate the bitmap fonts, fonts.md, fonts.sha256 and docs/fonts.md's size table (needs ttf2bmp and garmin-font-scaler)
fonts:
	$(call require_tool,ttf2bmp,$(TTF2BMP_VERSION))
	$(call require_tool,garmin-font-scaler,$(FONT_SCALER_VERSION))
	@mkdir -p $(FONT_STAGE)/fonts
	@for f in fonts.xml charsets.json resolutions.json; do \
	  ln -sf "$(CURDIR)/resources/fonts/$$f" $(FONT_STAGE)/fonts/ || exit 1; done
	@for f in resources/fonts/*.ttf; do n=$${f##*/}; \
	  ln -sf "$(CURDIR)/$$f" "$(FONT_STAGE)/fonts/$${n%%-*}DerivativePanorama-$${n#*-}" || exit 1; done
	@garmin-font-scaler --resources-dir $(FONT_STAGE) --table fonts.md
	@ref=$$(python3 -c 'import json; r = json.load(open("resources/fonts/resolutions.json"))["reference"]; print("resources-%s-%dx%d" % (r["shape"], *r["resolution"]))') && \
	  for f in $$(sed -nE 's/.*filename="([^"]+)\.fnt".*/\1/p' resources/fonts/fonts.xml); do \
	    cp "$$ref/fonts/$$f.fnt" "$$ref/fonts/$$f.png" resources/fonts/ || exit 1; done
	@python3 tools/check-font-config.py --write

# Pure Python, no SDK and no font tools, so it runs on a bare clone (with Git LFS).
## Check that the fonts agree with their configuration, the spec's size and docs/fonts.md
check-fonts:
	@echo "Checking the fonts..."
	@python3 tools/check-font-config.py

# The watch's terrain and the unit tests' golden values come from the design's simulator, which
# holds the one peak list. Plain Node, no packages.
## Regenerate resources/terrain/ and the golden values from the design's simulator (needs Node)
terrain:
	@node tools/from-simulator.mjs

## Check that the terrain and the golden values are the simulator's (needs Node)
check-terrain:
	@echo "Checking the terrain and the golden values..."
	@node tools/from-simulator.mjs --check

## Regenerate the licence's text in the build from resources/fonts/UFL-Ubuntu.txt
licence:
	@python3 tools/make-licence.py

## Check that the build carries the typefaces' licence, copyright and trademark, word for word
check-licence:
	@python3 tools/make-licence.py --check

## Check that the design, the watch's menu, the phone's screen and the properties have the same settings
check-settings:
	@echo "Checking the settings..."
	@python3 tools/check-settings.py

# The launcher icons: their size is a per-device property, so the icons and the per-product
# mapping in monkey.jungle are generated from the manifest and the device definitions by
# garmin-graphics-generator's icons command, with tools/launcher_icon.py drawing. The store
# covers, which the command does not know, are written and checked by the renderer itself. Both
# run in GRAPHICS_PYTHON, so that one Pillow draws everything: the checks compare pixels.
## garmin-graphics-generator's virtual environment
GRAPHICS_VENV ?= $(HOME)/.local/share/venvs/garmin-graphics-generator
## The Python icons and check-icons run in: GRAPHICS_VENV's, else python3
GRAPHICS_PYTHON ?= $(shell test -x "$(GRAPHICS_VENV)/bin/python" && printf '%s' "$(GRAPHICS_VENV)/bin/python" || echo python3)
GRAPHICS_TOOL_VERSION := 0.8.1
ICONS_TOOL = "$(GRAPHICS_PYTHON)" -c 'import sys; from garmin_graphics_generator.cli import main; \
  sys.argv[0] = "garmin-graphics-generator"; sys.exit(main())'
ICONS_README := --readme docs/graphics.md --readme-anchor 'Each supported product is mapped to the icon its device asks for'

define require_graphics_tool
@"$(GRAPHICS_PYTHON)" -c 'import sys; from importlib.metadata import version; \
  number = lambda v: tuple(int(part) for part in v.split(".")[:3]); \
  raise SystemExit(number(version("garmin_graphics_generator")) < number(sys.argv[1]))' \
  '$(GRAPHICS_TOOL_VERSION)' 2>/dev/null || { \
  echo "make $@ needs garmin-graphics-generator $(GRAPHICS_TOOL_VERSION) or newer, installed for"; \
  echo "GRAPHICS_PYTHON ($(GRAPHICS_PYTHON)); see docs/graphics.md."; exit 1; }
endef

## Check that GRAPHICS_PYTHON has garmin-graphics-generator, new enough for the icons [GRAPHICS_PYTHON]
check-garmin-graphics-generator:
	$(require_graphics_tool)
	@echo "garmin-graphics-generator is installed for $(GRAPHICS_PYTHON)."

## Regenerate the launcher icons, their mapping in monkey.jungle, docs/graphics.md's table and the store covers [GRAPHICS_PYTHON]
icons:
	$(require_graphics_tool)
	@$(ICONS_TOOL) icons -R tools/launcher_icon.py $(ICONS_README)
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py cover

## Check the launcher icons, their mapping and the store covers, and their pixels against the renderer [GRAPHICS_PYTHON]
check-icons:
	$(require_graphics_tool)
	@echo "Checking the launcher icons..."
	@$(ICONS_TOOL) icons $(ICONS_README) --check
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py check

## Check that the three manifests carry their pinned ids and agree on everything else
check-manifests:
	@echo "Checking the manifests..."
	@python3 tools/check-manifests.py

# Lite's release build must not depend on any Premium-only file.
## Check that Lite's release .prg is the same without the Premium files [DEVICE DEV_KEY]
check-lite:
	$(require_sdk)
	$(require_key)
	@SDK_BIN="$(SDK_BIN)" DEV_KEY="$(DEV_KEY)" tools/check-lite-invariant.sh $(DEVICE)

# What release.yml checks before it builds anything, run here before the tag exists.
## Check that VERSION (x.y.z, no v) can be tagged: the manifests, CHANGELOG.md and the store texts [VERSION]
check-release:
	@test -n "$(VERSION)" || { echo "Name the release:  make check-release VERSION=x.y.z"; exit 1; }
	@python3 tools/release-notes.py "v$(VERSION)"

## Test the refusals of the release check, tools/release-notes.py
test-release:
	@echo "Testing the release check..."
	@python3 tools/test-release-notes.py

## Test the device log step of tools/sideload.sh against a made-up watch
test-sideload:
	@echo "Testing the device log step of sideload..."
	@python3 tools/test-sideload.py

# Every check that needs no SDK, so it runs on a bare clone (with Node, for check-terrain).
## Run the consistency checks: the manifests, the fonts, the terrain, the licence, the settings, the tests of the tools, and the help
check: check-manifests check-fonts check-terrain check-licence check-settings test-release test-sideload check-help

## Remove build output
clean:
	@rm -rf PanoramaTime*.prg PanoramaTime*-settings.json test_build* *.debug.xml gen/ internal-mir/ external-mir/ export/ bin/ \
	  lite/resources-stamp premium/resources-stamp dev/resources-stamp
	@echo "Clean complete."

## List the targets and the variables
help:
	@python3 tools/make-help.py Makefile \
	  $(foreach v,$(shell python3 tools/make-help.py Makefile --variables),'$(v)=$(subst ','\'',$($(v)))')
	@test -x "$(SDK_BIN)/monkeyc" || echo "No Connect IQ SDK at SDK_BIN: the targets that run the SDK locally need one."

## Check that every target and variable has help
check-help:
	@echo "Checking the help..."
	@python3 tools/make-help.py Makefile --check
