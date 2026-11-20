# Test the local build if there is one, otherwise the installed binaries
ifneq "$(wildcard ../cropper)" ""
PROGDIR = ..
else
PROGDIR = /usr/bin
endif

all: test

test:
	@./run-tests.sh $(PROGDIR)

test-installed:
	@./run-tests.sh /usr/bin

clean:
	rm -rf tmp
