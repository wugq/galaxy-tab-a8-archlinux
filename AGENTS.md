# Rules for this repository

They apply to every change, by people and AI agents alike.

1. **Follow Nura.** Repository layout, packaging, the image and its defaults are done the
   way Nura does them. The kernel is the stable one from kernel.org, with the hardware
   support as patches. Give a reason for anything done differently. Upstream files that
   can be used unchanged are fetched at a fixed version, not copied. The exception is
   librehat: those files are kept here, so that the build does not need the repositories.
2. **The scope is the install image**: the hardware support and a basic KDE tablet.
   A basic tablet has the Plasma Mobile desktop with Wi-Fi, Bluetooth, sound, and power
   management, and these applications: settings, terminal, file manager, clock, camera,
   weather, and Discover. The user can remove them.
   The image is in English.
3. **Everything else is up to the user**: browsers, other applications, languages,
   fonts, input methods, compilers, and personal settings. The user knows how to install
   packages on Arch Linux.
4. **Hardware status is our own result.** "Works" means tested on our tablet running
   Arch Linux. That it works on Nura does not count; write "not tested".
5. **Credits are in the README**: links to Linux, Arch, KDE, Nura and librehat, and
   the AI agents that took part.
6. **English only**: documents, comments and commit messages.
   **Documents follow the FreeBSD style**, see
   [Writing Style](https://docs.freebsd.org/en/books/fdp-primer/writing-style/):
   - Be clear, be complete, be concise.
   - Each chapter starts with a synopsis, sections are numbered.
   - Instructions are imperative and in numbered steps. The reader is not "you".
   - No contractions, jokes, or vague words such as "should" and "might".
   - American spelling, a comma before the last "and" of a list.
   - Commands show a `#` prompt for root and a `%` prompt for a normal user.
   - One sentence per line in the source.
   - The chapters are building, installing, and hardware. Hardware that needs research has
     its own page in `docs/hardware/`: hardware, state, findings, next steps.
7. **Coding standards.** `tools/lint.sh` has no findings before a commit.
   - PKGBUILDs follow the
     [Arch package guidelines](https://wiki.archlinux.org/title/Arch_package_guidelines)
     and pass `namcap`. Own variables and functions start with `_`.
   - Shell scripts pass `shellcheck` and `shfmt -i 2`. They use `set -euo pipefail`
     and two spaces of indentation.
   - Package names, contents, and version rules follow
     [Nura](https://docs.nura.eco/pmaports/main/packaging.html): a change of a package
     increases `pkgrel`, or `pkgver` for the `device-*` packages.
   - A package of Arch Linux with our patches has its own name, such as `libcamera-gta8`,
     with `provides` and `conflicts` for the original. An update then does not replace it.
   - Settings do not replace those of the user: install defaults in `/etc/xdg` or a `.d`
     directory with only the lines that differ, list files in `/etc` in `backup`, and
     change single keys, not whole files.
   - Kernel patches follow the kernel's rules: one change each, clean in `checkpatch.pl`.
   - Comments explain why, not what.
   - Everything written in the documents is tested or verified. What readers know
     anyway is left out.
   - A document covers its subject evenly. One item does not get a section of its own
     when the others have one line.
8. **Order of work**: the repository and the image, then the basic hardware one part at a
   time. Cameras and GPS come last.
9. **Flashing**: only `boot`, `dtbo` and `userdata`. Never `vbmeta` or the partition table.
   The owner of the tablet flashes it, not an agent.
10. **No private information** in files, commits, packages or images: private mail
    addresses, home directories, SSH keys, network names, serial numbers. Samsung's
    firmware is not committed either. Check before each commit.
11. **Builds are local.** There is no pipeline on GitHub.
12. **The default account is Nura's**: `user` with the password `147147`.
