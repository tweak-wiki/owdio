.PHONY: local-ci server-test

local-ci:
	./scripts/local-ci.sh

server-test:
	cd server && mise x -- dart analyze --fatal-infos && mise x -- dart test
