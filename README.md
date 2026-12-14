# Riff Transposition Grid

Transpose a MIDI melody and choose a low-motion path through the reachable guitar frets.

![Sample run from Riff Transposition Grid](docs/demo.webp)

## Run

Install PowerShell 7 or newer. Run these commands from the repository root.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Replace `sample.json` with a JSON file following the same structure. The app prints a JSON report to standard output.

Supply melody notes and open strings as MIDI integers. Give strings in physical order from bass side to treble side. The path minimizes fret motion plus string distance within the fret limit. The first note begins at any playable position and contributes no movement. Set optional `stringChangeCost` from 0 to 30 to adjust the cost of crossing each string, with a default of 1.

## Verify

Run `python check.py` with Python 3.11 or newer after the build step when applicable. The check verifies the bundled scenario and confirms that an invalid input returns an error.
