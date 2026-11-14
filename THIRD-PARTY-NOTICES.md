# Third-party notices

## Omarchy

`plugins/nightcity.workspaces` keeps the workspace logic of Omarchy's built-in `omarchy.workspaces`
widget, and `plugins/nightcity.osd/OsdModel.js` is adapted from Omarchy's `omarchy.osd` plugin.

```
Copyright (c) David Heinemeier Hansson

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION
WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```
```
MIT License

## Cupertino for Omarchy

`Calculator.js`, `Converter.js` and `Programmer.js` in `plugins/nightcity.deck` come from
[Cupertino for Omarchy](https://github.com/TudorG03/macos-omarchy-theme), MIT licensed, by the same author.

## Fonts

`fonts/NightCityUI-*.ttf` is Rajdhani by the Indian Type Foundry, renamed and re-weighted by
`tools/make-ui-font.py`. It is licensed under the SIL Open Font License 1.1, included as
`fonts/OFL-Rajdhani.txt`. Rajdhani declares no Reserved Font Name.

`tools/get-fonts` downloads Rajdhani, Share Tech Mono and Orbitron from Google Fonts (all SIL OFL 1.1)
for the art generators; they are not part of this repository.

## Wallpapers

The five wallpapers in `theme/backgrounds`, their intros, the cursor theme and the sounds are generated
by the scripts in `tools/` and are covered by this repository's license.

The 17 community wallpapers are **not** included. `tools/fetch-wallpapers` downloads them from
[wallhaven.cc](https://wallhaven.cc) at install time; each ID in `tools/wallpapers.txt` links to its page
(`https://wallhaven.cc/w/<id>`) and its uploader. Rights remain with their creators, and the holocall
portrait is cut from one of them on your machine.

## Trademarks

Cyberpunk 2077, Night City, Johnny Silverhand, the Night City radio station names and related names are
trademarks of CD PROJEKT S.A. This is an unofficial fan project, not affiliated with or endorsed by
CD PROJEKT RED. No game assets are included.
