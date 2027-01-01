The engine of [sanguina](https://github.com/rafadc/sanguina) v0.3.3, commit 44db605 of 1 January 2027 (MIT, see LICENSE and THIRD-PARTY-NOTICES.md). These are the files of its `engine/`; its reader, its command and its tools are left out.

To take a newer one: the files of its `engine/` as they are in one commit, and then our changes merged in three ways, with those of 7157fa3 as the base.

Local changes:

- `text.blood`: `Glyph.from` is public and set on every letter, so the reader can follow the order of the content stream.
- `nav.blood`: `Doc.links` also gives the links that go nowhere (programs, other files, scripts), so the reader can say that it refuses them.
- Photographs apart from the rest of a page, so that the reader can change its colours and leave them alone. All of the logic is in a new file, `photo.blood`: it finds the photographs in the display list and draws them again alone, with their clips, groups and soft masks. The rest are the places that call it: `Doc.apart` (`doc.blood`) asks for them, `Drawn.photos` (`page.blood`) has them, `Image.tones` (`shade.blood`, `image.blood`) says how much a picture looks like a photograph, `Scene.photos` and `Scene.apart` (`scene.blood`) carry them from batch to batch, `later.blood` tells the threads that read pictures, and `Gen.group_picture` (`interp.blood`) takes no picture of a large group, in which a photograph could not be told from the rest. Without `Doc.apart` nothing is done.
- `Doc.unmarked` (`doc.blood`, `page.blood`): highlights and sticky notes are left out of the drawing, because the window draws them.
- `Doc.unboxed` (`doc.blood`, `annot.blood`): the borders of links are left out of the drawing, and `PageLink.boxed` (`nav.blood`) says which links have one, by the same rule (`Doc.boxed`), because the reader can choose a line under the words or no mark.
- `Fonts.letter` (`system.blood`): a letter of a font that is not in the file is looked for in our own font of that family before the one that `Doc.installed` gives, and that one is opened only when it is needed. It has a single style, so bold text of such fonts lost its weight, and it takes 23 MB.
- `trim` (`text.blood`): a letter ends where the next one begins. Some fonts do not say how wide their letters are, and the content takes back what is too much: each letter of such a text was a line of its own.
- `Gen.choose_font` (`interp.blood`): text in a font that the page does not have is drawn in ours for Helvetica, or for the signs of forms, as other readers do it; before, it was left out. `Doc.own_font` (`annot.blood`) is a part of `Gen.styled` that both use now.
- Two tests (`interp.blood`, `shade.blood`) copy what they take out of a list, as Blood 0.0.28 asks for it.
- `impl std.Default` without `pub` or `priv`, as Blood 0.0.29 asks for it.
- `crypt.blood`, `font.blood`, `info.blood` and `text.blood` find each part before they read it, as Blood 0.0.30 asks for it.

BloodmarQ took them from [Hyssop](https://github.com/nathanhoulamy/hyssop) (MIT, © 2026 The Hyssop contributors), commit ee0c4c4 of 31 December 2026, `vendor/sanguina`, which was at 0.3.0: all of the above are its changes. The files of 0.3.1, 0.3.2 and 0.3.3 were merged here, before Hyssop did. Ours are:

- `package.blood`, and `apart.blood`, which adds four questions to `Doc`.
- `SEEN_THROUGH` in `photo.blood`: a diagram that lets the page through is not a photograph.
- `Scene.need_again` in `photo.blood`: since 0.3.1 a page forgets which pixels of its soft masks are needed once it is painted, and the photographs are painted after it. Without this, a page with a photograph and a soft mask stopped the reader.
- The test of a picture drawn many times in `later.blood` has pictures of many sizes. The one of 0.3.1 fails on a fast Mac, as it does with no changes at all: the same picture 300 times fits in its millisecond.

To take a newer one from Hyssop, once it has 0.3.3 or later, copy that folder and put those back; `need_again` is not needed if theirs does it in another way.
