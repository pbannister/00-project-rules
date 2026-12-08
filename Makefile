#
#	Makefile for 00-project-rules.
#
#	This repository owns the shared rules that every project imports into
#	rules.out/. The commands that matter:
#
#		test:     run this repository's suite, including bundle packaging,
#		          HTTP/cache import, and end-to-end integration against
#		          00-project-skeleton.
#		bundle:   build the deterministic bundle for VERSION under bundles.out/.
#		release:  gate the version, tag it, and build its bundle.
#		publish:  push the branch + tag and publish the bundle to GitHub Releases.
#
#	Pinning or converting a project happens against one named project:
#	  sh tools/rules-pin.sh <project> [--dry-run] [--convert] [--force]

.PHONY: all test bundle release release-same-day publish publish-dry-run dry-run next manifest clean

all: test

test:
	sh tools/rules-test.sh

bundle:
	sh tools/rules-bundle.sh

dry-run:
	sh tools/rules-release.sh --dry-run

next:
	@sh tools/rules-release.sh --next

manifest:
	@echo "MANIFEST ($(shell grep -c . MANIFEST) files), version $(shell tr -d '[:space:]' < VERSION)"
	@cat MANIFEST

release:
	sh tools/rules-release.sh

# The exception, not the habit: initial build-out and corrections only.
release-same-day:
	sh tools/rules-release.sh --same-day

publish:
	sh tools/rules-publish.sh

publish-dry-run:
	sh tools/rules-publish.sh --dry-run

clean:
	rm -rf bundles.out
