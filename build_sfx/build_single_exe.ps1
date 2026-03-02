$ErrorActionPreference = "Stop"

$payloadPath = "c:\Users\tw815\OneDrive\Desktop\FRLG\build_sfx\payload.zip"
$csPath = "c:\Users\tw815\OneDrive\Desktop\FRLG\build_sfx\embedded_launcher.cs"
$outExe = "c:\Users\tw815\OneDrive\Desktop\FRLG\FRLG_Standalone.exe"

if (-not (Test-Path $payloadPath)) {
  throw "payload.zip not found: $payloadPath"
}

$payloadBytes = [System.IO.File]::ReadAllBytes($payloadPath)
$payloadSize = $payloadBytes.Length
$payloadBase64 = [System.Convert]::ToBase64String($payloadBytes)

$sb = New-Object System.Text.StringBuilder
$chunk = 120
for ($i = 0; $i -lt $payloadBase64.Length; $i += $chunk) {
  $len = [Math]::Min($chunk, $payloadBase64.Length - $i)
  [void]$sb.Append($payloadBase64.Substring($i, $len))
  [void]$sb.Append("`r`n")
}
$payloadWrapped = $sb.ToString()

$source = @"
using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;

internal static class Program
{
    private const long PayloadSize = ${payloadSize}L;
    private static readonly string PayloadBase64 = @"
$payloadWrapped
";

    [STAThread]
    private static int Main()
    {
        try
        {
            string root = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "FRLG_Standalone");
            string appDir = Path.Combine(root, "FRLG_files");
            string zipPath = Path.Combine(root, "payload.zip");

            Directory.CreateDirectory(root);

            bool needExtract =
                !Directory.Exists(appDir) ||
                Directory.GetFiles(appDir, "*.html", SearchOption.TopDirectoryOnly).Length == 0;

            if (!needExtract && File.Exists(zipPath))
            {
                var info = new FileInfo(zipPath);
                if (info.Length != PayloadSize) needExtract = true;
            }

            if (needExtract)
            {
                byte[] zipBytes = Convert.FromBase64String(PayloadBase64);
                File.WriteAllBytes(zipPath, zipBytes);

                if (Directory.Exists(appDir))
                {
                    Directory.Delete(appDir, true);
                }

                ZipFile.ExtractToDirectory(zipPath, root);
            }

            string[] htmlFiles = Directory.Exists(appDir)
                ? Directory.GetFiles(appDir, "*.html", SearchOption.TopDirectoryOnly)
                : Array.Empty<string>();
            string htmlPath = htmlFiles.Length > 0 ? htmlFiles[0] : "";

            if (string.IsNullOrWhiteSpace(htmlPath) || !File.Exists(htmlPath))
            {
                Console.Error.WriteLine("HTML file not found in FRLG_files.");
                return 1;
            }

            Process.Start(new ProcessStartInfo
            {
                FileName = htmlPath,
                UseShellExecute = true
            });

            return 0;
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine(ex.Message);
            return 1;
        }
    }
}
"@

[System.IO.File]::WriteAllText($csPath, $source, [System.Text.Encoding]::UTF8)

Add-Type `
  -Path $csPath `
  -ReferencedAssemblies "System.IO.Compression.FileSystem" `
  -OutputAssembly $outExe `
  -OutputType WindowsApplication

Get-Item $outExe | Select-Object FullName, Length, LastWriteTime
