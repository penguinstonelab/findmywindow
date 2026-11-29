.PHONY: build test install clean
build:   ; scripts/build.sh
test:    ; scripts/test.sh
install: ; scripts/build.sh --install
clean:   ; rm -rf build dist
