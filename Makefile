.PHONY: help verify test lint setup-dev packages rootfs iso all qemu-uefi qemu-bios smoke-test runtime-checks install-test repo-dev

SHELL := /usr/bin/env bash
PYTHON ?= python3

help:
	@echo "AsirOS 1.0 — Build & Verification Targets"
	@echo "  make verify      - Verify repository integrity, JSON tokens, LF endings, security rules"
	@echo "  make test        - Run cross-platform Python unit tests"
	@echo "  make lint        - Run ShellCheck on all bash scripts (Linux)"
	@echo "  make setup-dev   - Install Ubuntu LTS build toolchain (sudo, Linux only)"
	@echo "  make packages    - Build native asir-base & asir-branding .deb packages (Linux)"
	@echo "  make rootfs      - Construct isolated AsirOS root filesystem (sudo, Linux)"
	@echo "  make iso         - Assemble hybrid UEFI/BIOS AsirOS-1.0-amd64.iso + SBOM (sudo, Linux)"
	@echo "  make all         - Full Milestone 1 pipeline: verify -> packages -> rootfs -> iso"
	@echo "  make qemu-uefi   - Boot built ISO in QEMU/KVM (UEFI OVMF)"
	@echo "  make qemu-bios   - Boot built ISO in QEMU/KVM (Legacy BIOS)"
	@echo "  make smoke-test  - Run automated QEMU serial boot smoke test"
	@echo "  make runtime-checks - Boot ISO in QEMU and run Phase 2/3 runtime acceptance checks"
	@echo "  make install-test - Install via the graphical installer in QEMU (UEFI and BIOS), boot the disk, run checks"
	@echo "  make repo-dev    - Build signed local APT repo (INSECURE dev key, testing only)"

verify:
	$(PYTHON) scripts/verify-repo.py

test:
	$(PYTHON) -m unittest discover -s tests/unit -v

lint:
	shellcheck scripts/*.sh tests/smoke/*.sh installer/scripts/* packages/asir-base/files/usr/libexec/asiros-firstboot

setup-dev:
	sudo ./scripts/setup-dev-env.sh

packages:
	./scripts/build-packages.sh

rootfs:
	sudo ./scripts/build-rootfs.sh

iso:
	sudo ./scripts/build-iso.sh

all: verify packages rootfs iso

qemu-uefi:
	./scripts/test-qemu.sh --mode uefi

qemu-bios:
	./scripts/test-qemu.sh --mode bios

smoke-test:
	$(PYTHON) tests/smoke/qemu-boot-test.py --boot direct

runtime-checks:
	$(PYTHON) tests/smoke/qemu-runtime-checks.py

desktop-checks:
	$(PYTHON) tests/smoke/desktop-runtime-checks.py

install-test:
	$(PYTHON) tests/smoke/qemu-install-test.py --firmware uefi
	$(PYTHON) tests/smoke/qemu-install-test.py --firmware bios

repo-dev:
	./scripts/build-repo.sh --dev-key

security-scan:
	./scripts/scan-iso-security.sh

release-sign:
	./scripts/sign-release.sh
