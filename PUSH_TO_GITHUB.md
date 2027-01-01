# Push SIREN ZERO Web-first source to GitHub

The source package is kept in a local Git repository on branch `main`. The Git bundle delivered with the project preserves the commit history and can populate a new empty remote repository.

## 1. Create the destination repository

In the `jobthevibecoder-cloud` GitHub account, create a **private** repository named `siren-zero`.

Leave all initialization options unchecked: no README, `.gitignore` or license. The expected remote URL is:

```text
https://github.com/jobthevibecoder-cloud/siren-zero.git
```

## 2. Download the latest Git bundle

Use the `SIREN_ZERO_0.5.1-web-dev.bundle` file delivered with this source package. Save it to your Downloads folder.

Open PowerShell:

```powershell
cd $env:USERPROFILE\Downloads
git clone .\SIREN_ZERO_0.5.1-web-dev.bundle SIREN_ZERO
cd .\SIREN_ZERO
git remote add origin https://github.com/jobthevibecoder-cloud/siren-zero.git
git push -u origin main
```

Complete Git Credential Manager's browser sign-in if Git asks. Do not paste a password or personal access token into chat.

## 3. Run the Web build workflow

After pushing `main`, GitHub Actions runs the source validation and Web build workflow. You can also open **Actions → SIREN ZERO Web build → Run workflow**.

The workflow:

1. Runs static validation and Python tests.
2. Downloads Godot 4.8 Standard and Web export templates and verifies them against the official SHA-512 manifest.
3. Imports the project and runs a headless startup smoke.
4. Exports the release Web build and a separate debug Web QA build.
5. Packages the release ZIP with `index.html` at its root and a SHA-256 checksum.
6. Runs Chromium desktop movement/save and mobile touch joystick/look tests.
7. Uploads the itch.io-ready ZIP plus screenshots and JSON QA evidence as a workflow artifact.

Do not upload to itch.io until the workflow has passed and the exported screenshots have been visually reviewed.
