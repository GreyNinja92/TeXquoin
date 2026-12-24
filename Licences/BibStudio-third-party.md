# Third-party notices

BibStudio is an independent project. It is not affiliated with or endorsed by
the BibDesk project. Some files in this repository come from BibDesk or from
public BibTeX archives; they keep their original licences, given below.

## BibDesk

Source: <https://sourceforge.net/projects/bibdesk/> (Subversion trunk, r30906).

These files are taken from BibDesk, converted where noted:

| File in this repository | From BibDesk |
|---|---|
| `App/Templates/*` | `Templates/` (export and service templates) |
| `Sources/BibCore/Resources/TypeInfo.json` | `TypeInfo.plist` (entry types, field names and mappings), converted to JSON |
| `Sources/BibCore/Resources/CharacterConversion.json` | `CharacterConversion.plist` (Unicode ↔ TeX table), converted to JSON |
| `Tests/BibCoreTests/Fixtures/preamble.bib` | `testfiles/preamble.bib` |
| `Tests/BibCoreTests/Fixtures/tugboat.bib` | `testfiles/tugboat.bib` (see below) |
| `Tests/BibCoreTests/Fixtures/grosse-eric.bib` | `testfiles/grosse-eric.bib` (see below) |

BibStudio also implements BibDesk's file conventions (linked-file and group
comments, `@bibdesk_info`), its cite-key and AutoFile format language and its
template syntax, and was written while reading BibDesk's source code. Its own code is new; it does not copy BibDesk's
Objective-C.

BibDesk's licence:

```
This software is Copyright (c) 2001
Michael O. McCracken. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

- Redistributions of source code must retain the above copyright
  notice, this list of conditions and the following disclaimer.

- Redistributions in binary form must reproduce the above copyright
  notice, this list of conditions and the following disclaimer in
  the documentation and/or other materials provided with the
  distribution.

- Neither the name of Michael O. McCracken nor the names of any
  contributors may be used to endorse or promote products derived
  from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
"AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

## TeX bibliography archive

`tugboat.bib` (Nelson H. F. Beebe) and `grosse-eric.bib` (Eric Grosse) are
bibliographies from the TeX User Group bibliography archive at the University
of Utah (<https://ftp.math.utah.edu/pub/tex/bib/>), distributed with BibDesk as
test files. They are used unchanged, as parser test data.
