import Foundation

extension WindowsRemoteProvider {
    static let homeDirectoryScript = PowerShellScript.prelude(
        operationBody: """
        [Environment]::GetFolderPath('UserProfile')
        """
    )

    static let driveListScript = PowerShellScript.prelude(
        operationBody: """
        [System.IO.DriveInfo]::GetDrives() | ForEach-Object {
            [pscustomobject]@{
                Name = $_.Name.Substring(0, 1)
                Root = $_.RootDirectory.FullName
                Free = if ($_.IsReady) { [int64]$_.AvailableFreeSpace } else { $null }
                Used = if ($_.IsReady) { [int64]($_.TotalSize - $_.AvailableFreeSpace) } else { $null }
            }
        }
        """
    )

    static let listScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        if ($Arguments.path.Length -ge 180) { $Arguments.path = '\\\\?\\' + $Arguments.path }
        function Convert-Item($Item) {
            [pscustomobject]@{
                Name = $Item.Name
                FullName = $Item.FullName
                PSIsContainer = [bool]($Item -is [IO.DirectoryInfo])
                Attributes = $Item.Attributes.ToString()
                Length = if (($Item -is [IO.DirectoryInfo])) { $null } else { [int64]$Item.Length }
                LastWriteTimeUtc = [int64]([DateTimeOffset]$Item.LastWriteTimeUtc).ToUnixTimeMilliseconds()
            }
        }

        try {
            $children = if ($Arguments.path.Length -ge 180) { [IO.DirectoryInfo]::new($Arguments.path).GetFileSystemInfos() }
                else { Get-ChildItem -LiteralPath $Arguments.path -Force }
            $children | Where-Object {
                [bool]$Arguments.showHidden -or -not ($_.Attributes -band [System.IO.FileAttributes]::Hidden)
            } | ForEach-Object { Convert-Item $_ }
        } catch {
            $cause = $_.Exception.GetBaseException()
            if ($cause -is [UnauthorizedAccessException] -or $_.CategoryInfo.Category -eq 'PermissionDenied') { throw 'folderDenied' }
            if ($cause -is [IO.DirectoryNotFoundException] -or $_.CategoryInfo.Category -eq 'ObjectNotFound' -or
                ($cause.HResult -band 65535) -in @(2,3)) {
                $folder = [IO.DirectoryInfo]::new($Arguments.path)
                if ($folder.Attributes -ne -1 -and ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                    throw 'targetMissing'
                }
                throw 'folderMissing'
            }
            throw
        }
        """
    )

    private static let loadWindowsItem = """
        if ($Arguments.path.Length -ge 180) {
            $Arguments.path = '\\\\?\\' + $Arguments.path
            $item = if ([IO.File]::GetAttributes($Arguments.path) -band [IO.FileAttributes]::Directory) {
                [IO.DirectoryInfo]::new($Arguments.path)
            } else { [IO.FileInfo]::new($Arguments.path) }
        } else { $item = Get-Item -LiteralPath $Arguments.path -Force }
        """

    static let statScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        \(loadWindowsItem)
        [pscustomobject]@{
            Name = $item.Name
            FullName = $item.FullName
            PSIsContainer = [bool]($item -is [IO.DirectoryInfo])
            Attributes = $item.Attributes.ToString()
            Length = if (($item -is [IO.DirectoryInfo])) { $null } else { [int64]$item.Length }
            LastWriteTimeUtc = [int64]([DateTimeOffset]$item.LastWriteTimeUtc).ToUnixTimeMilliseconds()
        }
        """
    )

    static let smallFileReadScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        [Convert]::ToBase64String([System.IO.File]::ReadAllBytes([string]$Arguments.path))
        """
    )

    static let folderSizeScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        \(loadWindowsItem)
        if (-not ($item -is [IO.DirectoryInfo])) { [int64]$item.Length; return }
        $folders = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
        if ($Arguments.path.Length -lt 180) { $Arguments.path = '\\\\?\\' + $Arguments.path }
        $folders.Push([IO.DirectoryInfo]::new($Arguments.path))
        $sum = [int64]0
        while ($folders.Count) {
            foreach ($child in $folders.Pop().GetFileSystemInfos()) {
                if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($child -is [IO.DirectoryInfo]) { $folders.Push($child) }
                else { $sum += $child.Length }
            }
        }
        $sum
        """
    )

    static let readSymlinkScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        \(WindowsOperationScripts.filesystemHelpers)
        $target = [DetoursOperationFiles]::Observe('\\\\?\\' + $Arguments.path).linkTarget
        [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($target))
        """
    )

    static let versionScript = PowerShellScript.prelude(
        operationBody: """
        param($Arguments)
        \(loadWindowsItem)
        $hash = if (($item -is [IO.DirectoryInfo])) { '' } else { (Get-FileHash -LiteralPath $Arguments.path -Algorithm SHA256).Hash.ToLowerInvariant() }
        [pscustomobject]@{
            SHA256 = $hash
            LastWriteTimeUtc = [int64]([DateTimeOffset]$item.LastWriteTimeUtc).ToUnixTimeMilliseconds()
        }
        """
    )

}
