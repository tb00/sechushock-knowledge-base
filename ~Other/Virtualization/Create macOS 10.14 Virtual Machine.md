[metadata]: # (/*
Title: Create macOS 10.14 (Mojave) VM
Description: Create an Apple macOS 10.14 (Mojave) Vmware virtual machine
Author: Tamas Bures
Date: 2020-03-19
Template: index
*/)

# Create macOS 10.14 (Mojave) VM

**Prerequisite:** You need a working Apple macOS to create one.

1. [Download Mojave installer from App Store](https://itunes.apple.com/hu/app/macos-mojave/id1398502828?ls=1&mt=12).
2. Create `.dmg` disk with Terminal.

	```bash
	hdiutil create -o /tmp/mojave -size 7900m -volname mojave -layout SPUD -fs HFS+J
	```

3. Mount `/tmp/mojave.dmg` disk to your macOS.

	```bash
	hdiutil attach /tmp/mojave.dmg -noverify -mountpoint /Volumes/mojave
	```

4. Create macOS Mojave Installer.

	```bash
	sudo /Applications/Install\ macOS\ Mojave.app/Contents/Resources/createinstallmedia \ 
	--volume /Volumes/mojave --nointeraction
	```

5. Unmount disk.

	```bash
	hdiutil detach /volumes/Install\ macOS\ mojave
	```

6. Convert `/tmp/mojave.dmg` Disk to `.iso` disk.

	```bash
	hdiutil convert /tmp/mojave.dmg -format UDTO -o ~/Desktop/mojave.cdr
	```

7. Rename and move the image file to macOS Desktop.

	```bash
	mv ~/Desktop/mojave.cdr ~/Desktop/mojave.iso
	```