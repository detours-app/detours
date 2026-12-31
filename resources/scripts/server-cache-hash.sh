#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/../.."

{
    for DETOURS_PATH in src/Server src/Shared src/RemoteOperationSupport src/FilesystemPrimitives src/SevenZip src/ArchiveStreamBridge src/LinuxStaticFoundationGuard Tests/DetoursProcessTests resources/fixtures/rar resources/fixtures/content-search; do
        if [ -d "$DETOURS_PATH" ]; then
            find "$DETOURS_PATH" -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256
        fi
    done
    shasum -a 256 Tests/ServerArchiveOperationsTests.swift
    shasum -a 256 Tests/ServerArchiveStreamTests.swift
    shasum -a 256 Tests/ServerRarExtractionTests.swift
    shasum -a 256 Tests/RarTestCorpus.swift
    shasum -a 256 Tests/ServerOperationArchiveTests.swift
    shasum -a 256 Tests/ServerOperationExtractionTests.swift
    shasum -a 256 Tests/ServerLegacyMutationTests.swift
    shasum -a 256 Tests/ServerAcceptedMutationTests.swift
    shasum -a 256 Tests/OperationFilesystemTests.swift
    shasum -a 256 Tests/OperationPublicationTests.swift
    shasum -a 256 Tests/OperationContentProofTests.swift
    shasum -a 256 Tests/OperationManifestTests.swift
    shasum -a 256 Tests/ServerOperationServiceTests.swift
    shasum -a 256 Tests/ServerOperationTreeCopyTests.swift
    shasum -a 256 Tests/ServerOperationPreparationTests.swift
    shasum -a 256 Tests/ServerOperationPermanentDeleteTests.swift
    shasum -a 256 Tests/ServerOperationTrashTests.swift
    shasum -a 256 Tests/ServerOperationBackupTests.swift
    if [ -f resources/Servers/.pdf-hash ]; then shasum -a 256 resources/Servers/.pdf-hash; fi
    shasum -a 256 resources/scripts/build-server-linux.sh resources/scripts/build-server-container.sh
    shasum -a 256 resources/scripts/build-server-darwin.sh
} | shasum -a 256 | awk '{print $1}'
