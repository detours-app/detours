import Foundation

extension PowerShellChannel {
    static let dispatcherBase64 = dispatcherScript.utf16LittleEndianData.base64EncodedString()

    static let standardStreams = #"""
    $ErrorActionPreference = 'Stop'
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    # Use file streams for SSH pipes, as PowerShell's SSHProcessMediator does.
    # https://github.com/PowerShell/PowerShell/issues/14478
    Add-Type -TypeDefinition @'
    using System;
    using System.IO;
    using System.Runtime.InteropServices;
    using Microsoft.Win32.SafeHandles;
    public static class DetoursStandardStreams {
        [DllImport("kernel32.dll", SetLastError = true)]
        private static extern IntPtr GetStdHandle(int kind);
        // A persistent client never half-closes stdin between requests. Observe EOF
        // even while a command is busy, without competing for the next frame.
        public static System.Threading.Tasks.Task<byte[]> Next(FileStream input, bool readOnly) {
            return System.Threading.Tasks.Task.Run(() => {
                byte[] header = new byte[4];
                int offset = 0;
                while (offset < 4) {
                    int count = input.Read(header, offset, 4 - offset);
                    if (count == 0) {
                        // PowerShell exit handlers can wait two seconds for a running pipeline.
                        // A cancelled search or watch owns no changes to finish.
                        if (readOnly) System.Diagnostics.Process.GetCurrentProcess().Kill();
                        Environment.Exit(0);
                    }
                    offset += count;
                }
                return header;
            });
        }
        public static FileStream Open(int kind, FileAccess access) {
            var handle = new SafeFileHandle(GetStdHandle(kind), false);
            if (handle.IsInvalid) { throw new IOException("SSH standard stream is unavailable."); }
            return new FileStream(handle, access, 4096, false);
        }
    }
    '@
    $stdinStream = [DetoursStandardStreams]::Open(-10, [System.IO.FileAccess]::Read)
    $stdoutStream = [DetoursStandardStreams]::Open(-11, [System.IO.FileAccess]::Write)

    """#

    private static let dispatcherScript = standardStreams + "\n" + #"""
    function Read-Exact([int]$Count) {
        $buffer = [byte[]]::new($Count)
        $offset = 0
        while ($offset -lt $Count) {
            $read = $stdinStream.Read($buffer, $offset, $Count - $offset)
            if ($read -le 0) {
                if ($offset -eq 0) { return $null }
                throw "Unexpected end of PowerShell request stream."
            }
            $offset += $read
        }
        return $buffer
    }

    function Get-DetoursFailure($Record, [string]$Path) {
        if ($Record.Exception.Message -in @('targetMissing','folderMissing','folderDenied') -or
            $Record.Exception.Message -like 'RAR_*') { return $Record.Exception.Message }
        $cause = $Record.Exception.GetBaseException()
        $code = if ($cause -is [ComponentModel.Win32Exception]) { $cause.NativeErrorCode }
            elseif ($cause -is [UnauthorizedAccessException]) { 5 }
            elseif ($cause -is [IO.IOException]) { $cause.HResult -band 65535 }
            elseif ($Record.CategoryInfo.Category -eq 'ObjectNotFound') { 2 }
            elseif ($Record.CategoryInfo.Category -eq 'PermissionDenied') { 5 }
            else { 0 }
        $name = ($Path -split '[\\/]')[-1]
        "WIN|$code|$name|" + $Record.Exception.Message
    }
    function Write-Frame([string]$Json) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Json)
        $len = [System.BitConverter]::GetBytes([uint32]$bytes.Length)
        if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($len) }
        $stdoutStream.Write($len, 0, 4)
        $stdoutStream.Write($bytes, 0, $bytes.Length)
        $stdoutStream.Flush()
    }

    while ($true) {
        $lengthBytes = if ($null -eq $nextFrame) { Read-Exact 4 } else { $nextFrame.Result }
        if ($null -eq $lengthBytes) { break }
        $lengthBytes = [byte[]]$lengthBytes
        if ([System.BitConverter]::IsLittleEndian) { [array]::Reverse($lengthBytes) }
        $length = [System.BitConverter]::ToUInt32($lengthBytes, 0)
        $payloadBytes = Read-Exact ([int]$length)
        $request = [System.Text.Encoding]::UTF8.GetString($payloadBytes) | ConvertFrom-Json
        try {
            if ($request.persistent) { $nextFrame = [DetoursStandardStreams]::Next($stdinStream, ($request.operation -eq 'Find')) }
            if ($request.cacheProtocol -and $null -ne $protocolBlock) {
                $block = $protocolBlock
            } else {
                $script = [System.Text.Encoding]::Unicode.GetString([System.Convert]::FromBase64String($request.script))
                $block = [scriptblock]::Create($script)
                if ($request.cacheProtocol) { $protocolBlock = $block }
            }
            $arguments = $request.argumentsJSON | ConvertFrom-Json
            $result = & $block $arguments
            $retire = $request.cacheProtocol -and ($result.receipt._0.failure -or
                $result.receipt._0.outcome -in @('failedUnchanged','partial','unknown'))
            $resultJson = $result | ConvertTo-Json -Compress -Depth 100
            if ($null -eq $resultJson) {
                $resultJson = 'null'
            } else {
                $resultJson = [string]$resultJson
            }
            Write-Frame (@{ id = [uint64]$request.id; ok = $true; resultJSON = $resultJson; retire = $retire } | ConvertTo-Json -Compress -Depth 4)
            if ($retire) { break }
            $result = $resultJson = $payloadBytes = $request = $arguments = $script = $block = $null
        } catch {
            $path = $arguments.path
            if (-not $path -and $arguments.request) {
                $params = @($arguments.request.PSObject.Properties)[0].Value
                $path = $params._0.path.windows._0
                if (-not $path) { $path = $params.location.path.windows._0 }
            }
            $failure = Get-DetoursFailure $_ $path
            Write-Frame (@{ id = [uint64]$request.id; ok = $false; error = $failure } | ConvertTo-Json -Compress -Depth 4)
            break
        }
    }
    """#
}
