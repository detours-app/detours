# Security

Detours connects to your servers and can change files there. If you find a weakness, please tell me before you publish it.

## Report a vulnerability

Open a [private report](https://github.com/detours-app/detours/security/advisories/new) on GitHub. You need a GitHub account. Only you and the maintainers can read the report.

Please include the following.

- The version, shown under Detours > About Detours
- What an attacker needs and what they could do
- The steps or files to reproduce it

Please do not open a public issue for a vulnerability.

## What happens next

I confirm your report within three working days and tell you within ten days whether I can reproduce it. Once a fix is out, I publish an advisory and name you if you like. Please give me up to 90 days before you publish details yourself.

If you look for weaknesses in good faith, I will not take legal action against you. Test only on your own computers and servers, and leave other people's data alone. There is no reward programme.

## Which versions get fixes

Only the [latest release](https://github.com/detours-app/detours/releases/latest) gets security fixes. Choose Detours > Check for Updates to install it.

## What is covered

- The Mac app
- The helper that Detours installs in `~/.detours-server` on Linux and Mac servers
- The commands Detours runs on Windows servers
- Updates, the disk image and the [Homebrew tap](https://github.com/detours-app/homebrew-tap)

Detours uses the SSH program, settings and keys on your Mac. Please report weaknesses in OpenSSH or macOS to those projects.

## How updates are protected

Every release is signed with an Apple Developer ID and notarised by Apple. Detours also checks a separate signature on each update before it installs it.

Marco Früh
