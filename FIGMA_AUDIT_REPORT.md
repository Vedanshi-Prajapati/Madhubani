 # Figma Design Audit Report — Madhubani (`artform`)

**Figma Reference:** `madhubani` — Section `254:382` (`app screens`, base artboard `402 × 874`)  
**Codebase Audited:** `/Users/vedanshi/Madhubani/artform/` (`.swift` views, models, state, theme, assets, and `project.pbxproj`)

---

## 1. Executive Summary

The SwiftUI implementation in `/Users/vedanshi/Madhubani/artform/` establishes the core Madhubani visual mood (textured parchment `backg` background, `Fraunces` typeface bundled, warm terracotta `#C15023` CTAs, cream `#FFF7E7` / `#F5EDD6` surfaces, and a 3-tab floating navigation bar). However, there are significant **structural, missing-screen, interaction, and design-token divergences** between the current app and Figma section `254:382`:

### Top Critical & Structural Gaps
1. **Missing Level Intro Screen (`437:3007`):** Tapping `"PLAY"` on `RoadmapView` navigates straight to `DrawScreen`, skipping the Level Intro screen entirely. Supporting level metadata (motif title, cultural description, difficulty 1–5, estimated time, motif category) is absent from `LevelData.swift` and `Models.swift`.
2. **Floating Navigation Bar vs. Drawing Toolbar Overlap (`DrawScreen.swift` vs `274:831`):** `RootTabs` (`RootFlow.swift`) overlays the `296 × 64` bottom navigation pill globally across pushed screens, while `DrawScreen` gives `bottomArea` only `.padding(.bottom, 16)`. On `DrawScreen`, `FloatingToolbar` sits directly underneath / collides with the `RootTabs` navigation bar (whereas `FreeDrawView` works around it with `.padding(.bottom, 84)` + `.padding(.bottom, 16)`).
3. **Broken Drawing Engine, Assist Pipeline & UI Wiring (`DrawScreen.swift`, `FreeDrawView.swift`, `CanvasView.swift`, `AssistEngine.swift`, `VisionTemplateProcessor.swift`):**
   - **Eraser is non-functional in both `DrawScreen` and `FreeDrawView`:** `DrawScreen` drops `.eraser` in its `activeTool` binding (`case .eraser: break`), `FreeDrawView.swift:33` sets `tool = .eraser`, `CanvasUIView` (`CanvasView.swift:139-151`) only records strokes when `activeTool == .brush`, and `CanvasEngine` lacks erase strokes.
   - **Pattern changes ignored on `DrawScreen`:** `DrawScreen` never observes `fillPattern` changes (`store.config.pattern` stays `.dots`), and `CanvasEngine.PatternKind` lacks `.waves` and `.checks`.
   - **Template ignored on flood fill:** `DrawScreen.configureEngine()` sets `store.config.boundaryIncludesTemplate = false` (`DrawScreen.swift:370`), so Bucket (`PaintBucket`) and Pattern (`PaintBrushBroad`) fills ignore level template outlines (`l1`–`l15`) and stop only at user-drawn ink.
   - **Dead `AssistEngine` & `VisionTemplateProcessor` + `symmetryOn` latch:** `AssistEngine` (`AssistEngine.swift:5-68`) and `VisionTemplateProcessor` (`VisionTemplateProcessor.swift:6-89`) are completely unwired/unused; Assist mode only toggles `stabilizerOn` (`lowPassSmooth(alpha: 0.22)` in `CanvasEngine.swift:149`) with no contour snapping. `selectedTab` also initializes to `.draw` while `assistOn` and `symmetryOn` initialize to `true`, and tapping `.assist` latches `symmetryOn = false` (`DrawScreen.swift:340-349`, `FreeDrawView.swift:242-251`) with no UI control to re-enable it.
4. **Level Completion Is a Half-Sheet Instead of Full-Screen + Drops Reflection & Progression (`355:1479`, `418:2813`):** `LevelCompleteSheet` uses `.presentationDetents([.medium])`, changes `"NEXT LEVEL"` to `"BACK TO JOURNEY"`, omits the level motif subtitle, does not persist `reflectionNote`, and `DrawScreen.handleComplete()` bypasses `AppState.completeLevel` (so Core Data `LevelProgressEntity.isCompleted` is never updated).
5. **Color Popover & Toolbar Divergence (`ToolBar.swift`, `MTheme.swift` vs `282:1390`, `388:3026`, `278:1575`):** Figma uses a compact `171px` 4-row palette list (`Ember`, `Festive`, `Nature`, `Regal`, 4 swatches each) and a `362 × 52` 7-control toolbar with no collapse button. The app implements a `230pt` scrolling-tab palette (`Classic`, `Earthy`, `Indigo`, `Festive`, 10–11 swatches each), an extra collapse chevron, SF Symbols (including invalid `"paint.bucket.classic"`) instead of custom icons, `0.4s` long-press-only menus, missing tap-outside popover dismissal, and `Georgia` fonts in popovers.
6. **Zoom HUD Missing Slider (`378:1585`):** Both `DrawScreen` and `FreeDrawView` render a minimal `[- 1.0× +]` `.ultraThinMaterial` pill with monospaced text instead of Figma's `#FFF7E7` `#E4D4BA`-bordered pill with `"1.5"` in `Fraunces` and the `184px` interactive zoom slider.
7. **Journey Node Visual States & Asset Mapping (`RoadmapView.swift` vs `253:208`, `282:2369`):** Locked nodes show a level number and a top-right badge instead of a centered lock with no number; completed nodes add an unrequested dashed inner ring and green checkmark badge; `"PLAY"` replaces `"Start"`; and `levelCircle1..6` asset order diverges from Figma.
8. **Gallery Layout, Reflection Card & Empty Asset (`GalleryViews.swift` vs `285:3486`: `253:252`, `253:254`, `378:1873`, `393:2747`):** `GalleryView` uses a centered system nav title instead of left-aligned `"Gallery"`; `emptyGallery.png` includes baked-in white sidebars; `GalleryView` list cards and `ArtworkDetailView` title/date card use `#FFF7E7` with borders instead of borderless `#FBFCF8` (while `ArtworkDetailView`'s image card uses `#FBFCF8` with a `1px #E3D2AC` border); `ArtworkDetailView` lacks the Save/Download action and the 3rd Reflection Quote card.

---

## 2. Cross-Cutting: Design System, Navigation & Assets (Figma `282:1390`)

### 2.1 Typography & Variable Font Configuration
* **Figma (`254:382`):** Uses `Fraunces` (variable font with `SOFT 0`, `WONK 1`) across nearly all headings, tabs, buttons, labels, popovers, and zoom numbers. A few Figma nodes carry `Source Serif Pro` (`Complete` CTA `274:835`, `preview` modal `280:1375`/`281:1376`, `COMPLETION` input `355:1507`/`418:2772`, `zoomed` scale `388:3323`) or `DM Mono` (`preview` zoom `280:1297`).
* **App (`artform/Fraunces-*.ttf`, `project.pbxproj:422-425, 461-464`, `MTheme.swift:28-31, 46-75`):**
  * Variable fonts `Fraunces-VariableFont_SOFT,WONK,opsz,wght.ttf` and `Fraunces-Italic-VariableFont_SOFT,WONK,opsz,wght.ttf` are registered in `INFOPLIST_KEY_UIAppFonts`.
  * **Variable axis gap:** SwiftUI calls `.font(.custom("Fraunces", size: ...))` do not explicitly set `SOFT 0` / `WONK 1` variation axes, and `MFonts.make(family:size:weight:)` (`MTheme.swift:59-75`) ignores the `weight` parameter for `.sourceSerif`, returning plain `"Fraunces"`.
  * **Legacy enum & font leaks:** `AppFontFamily` still names the serif case `.sourceSerif`, `MTheme.body` uses `.sfPro` (`Font.system`), and several views hardcode non-Fraunces fonts:
    * `DrawScreen.swift:165`: `.font(.custom("Georgia-BoldItalic", size: 16))` (`templateExpandedOverlay` title)
    * `DrawScreen.swift:233` & `FreeDrawView.swift:191`: `.font(.system(size: 15, weight: .medium, design: .monospaced))` (zoom value)
    * `ToolBar.swift:313`: `.font(.custom("Georgia", size: 11))` (`ThemeChip`)
    * `ToolBar.swift:388`: `.font(.custom("Georgia", size: 13))` (`VerticalMenu`)
    * `ToolBar.swift:466`: `.font(.system(size: 10, weight: .medium))` (`ToolbarButton` tooltip)

### 2.2 Colors & Surface Tokens
| Token / Usage | Figma (`254:382`) | Current App (`MTheme.swift` & Views) | Difference |
| :--- | :--- | :--- | :--- |
| Primary CTA | `#C15023` | `MTheme.accent = #C15023` (used on Onboarding, DrawScreen, Completion; `#C8392B` on Roadmap `"PLAY"` capsule) | Roadmap `"PLAY"` uses `#C8392B` instead of `#C15023`. |
| Warm Brown Text / Icon | `#72200A` | Used inconsistently (`#72200A` in Onboarding/Tabs/Gallery empty; `#665C4B` in Gallery dates & Roadmap; `MTheme.ink = #1A1009` in Gallery titles & Detail) | Gallery dates/titles & Detail title use `#665C4B` / `#1A1009` instead of `#72200A` / `#171717` / `#262626`. |
| Light Primary Ink | `#262626` / `#171717` / `#121212` / `#000000` | `MTheme.ink = #1A1009`, plus `#171717`, `#121212`, `#000000`, `#1A1A1A` | Minor ink mismatches on Gallery cards and Roadmap numbers. |
| Stone | `#343330` | Not defined in `MTheme` | Missing token. |
| Toolbar / Info Card Fill & Border | `#F5EDD6`, border `#E3D2AC` | `MTheme.paper = #F5EDD6`, `MTheme.border = #C9A96E` | `FloatingToolbar` and `VerticalMenu`/`PalettePanel` use `#C9A96E` border instead of `#E3D2AC` (popovers use `#C9A96E` in Figma, toolbar uses `#E3D2AC`). |
| Active Tool Fill & Border | `#F0D9A8`, border `#C9A96E` | `MTheme.selectedFill = #F0D9A8`, `MTheme.border = #C9A96E` | Matches. |
| Popover Selected Row | `#D6A8002E` | `MTheme.selectedFill` (`#F0D9A8`) | Different selected row tint in `VerticalMenu`. |
| Gallery Card / Canvas Surface | `#FBFCF8` (no border on gallery cards `393:2747` / detail cards; `#F6F0DE` on zoomed preview backdrop) | `GalleryView` list cards (`GalleryViews.swift:82-86`) and `ArtworkDetailView` title/date card (`GalleryViews.swift:177-181`) use `#FFF7E7` + `1px #E3D2AC`; `ArtworkDetailView` artwork image card (`GalleryViews.swift:131-135`) uses `#FBFCF8` + `1px #E3D2AC`; Canvas uses `MTheme.paper` (`#F5EDD6`) | **High:** Canvas card (`DrawScreen.swift:186`, `FreeDrawView.swift:102`) is `#F5EDD6` instead of `#FBFCF8`; Gallery list & title/date cards use `#FFF7E7` + border instead of borderless `#FBFCF8`; Detail image card already uses `#FBFCF8` but adds a `1px #E3D2AC` border. |
| Zoom Scale Surface | `#FFF7E7`, border `#E4D4BA` | `.ultraThinMaterial`, border `MTheme.border.opacity(0.35)` | Glass material instead of solid `#FFF7E7`. |

### 2.3 Floating Bottom Navigation Bar (`RootFlow.swift` `RootTabs` vs Figma `271:4534`)
* **Dimensions & Styling:** Both use `296 × 64` capsule (`p-[4px]`, `#FFF7E7`, selected pill `#EEE4D1`, `Fraunces` `10pt` `#72200A`).
* **Icons:** Figma uses custom `28 × 28` vector icons (`Map`, `Images`, `PencilCircle` featuring a custom Madhubani `'A'`-in-circle emblem). App uses `16pt` SF Symbols (`"map"`, `"photo.on.rectangle"`, `"pencil.tip"` in `RootFlow.swift:39-43`).
* **Tab Padding & Tracking:** Figma uses `px-[30px] py-[8px]` and `tracking-[0.05px]`; app uses `.frame(maxWidth: .infinity).padding(.vertical, 8)` with no letter tracking.
* **Presence & Overlap:**
  * In Figma, `Navigation` (`271:4534`) sits below content on all main screens, including `Level Screen` (`y = 775` cleanly below the `toolbar`).
  * In the app, `RootTabs` (`RootFlow.swift:46-102`) overlays `Navigation` over all child `NavigationStack` views. On `DrawScreen` (`DrawScreen.swift:54`), `bottomArea` only has `.padding(.bottom, 16)`, causing `FloatingToolbar` to overlap behind/into the `RootTabs` bar (`64pt + 12pt = 76pt` from bottom).
  * On `FreeDrawView` (`FreeDrawView.swift:55`), there is a **nested `NavigationStack`** inside `RootTabs`'s existing `NavigationStack` (`RootFlow.swift:60-63`).

### 2.4 Assets & Custom Iconography (`Assets.xcassets/`)
* **`logo.imageset/logo2.png` (`276 × 164`):** Used in `OnboardingView` (`RootFlow.swift:127`). Note that Figma Loader (`380:2178`) shows a circular/symmetric `276 × 276` lotus logo (`Group 20` + `Group 21`), whereas `logo2.png` is the half-lotus emblem (`276 × 164`) used in Welcome (`380:2357`).
* **`emptyGallery.imageset/emptyGallery.png` (`677 × 369`):** Has wide solid white margins on both left and right sides of the square framed illustration, causing visible white bars in `GalleryView` (`GalleryViews.swift:15-18`), whereas Figma (`378:1873`) crops tightly to the `263 × 250` framed illustration.
* **`levelCircle1..6` (`341 × 343`):** Colored lotus medallions exist (1=Pink, 2=Purple, 3=Blue, 4=Green, 5=Yellow/Gold, 6=Red/Coral), but there is no grey locked asset (`Property 1=grey` in Figma) — the app uses `.saturation(0).opacity(0.55)`.
* **Missing Custom Icons:** No custom SVG/PDF/PNG assets exist for Navigation (`Map`, `Images`, `PencilCircle` with `'A'` mark), Mode Switcher (`HandPointing`, `Sparkle`), Toolbar (`PaintBrush`, `PaintBucket`, `PaintBrushBroad`, `Eraser`, `ArrowUUpLeft`, `ArrowUUpRight`), Pattern menu icons, Onboarding 5-petal lotus divider (`OnboardingFolkFlower` draws 6 circles in SwiftUI instead of a 5-petal lotus), or Gallery/Detail icons (`ShareFat`, `DownloadSimple`, `DotsThreeOutlineVertical`, `LockSimple`, `CaretLeft`, `PencilSimple`).

---

## 3. Screen-by-Screen Detailed Audit

### 3.1 Onboarding — Loader (`LoaderScreen.swift` vs Figma `380:2177` / `380:2178`)
* **Background:** Both use full-bleed `backg` (`backg-2 1`).
* **Center Visual:**
  * **Figma (`380:2178`):** Centered `276 × 276` static/vector lotus logo (`Group 20` + `Group 21` in `#B85A34` / `#E8C9A9` tones).
  * **App (`LoaderScreen.swift:40-48`):** Uses `LottieView` loading `loader.lottie` (`Assets.xcassets/loader.dataset`) inside a `200 × 200` frame for `2.2s` (`RootFlow.swift:12`), and reuses it as `LevelLoadingView` (`LoaderScreen.swift:50-65`) for `1.6s` on every level launch (Figma has no inter-level loading screen).

### 3.2 Onboarding — Welcome Screen (`RootFlow.swift` `OnboardingView` vs Figma `380:2177` / `380:2357`)
* **Medallion (`RootFlow.swift:123-136`):** `213 × 213` circle (`#FEF1E1` fill, `3px` `#BB623F` border) closely matches Figma. Inside, `logo` (`logo2.png`, `276 × 164`) is rendered at `.frame(width: 180, height: 180)` (`~84.5%` width, aspect-fit height `~107pt`, matching Figma's `w-[84.69%] h-[50.32%]`).
* **Vertical Spacing (`RootFlow.swift:138-173`):** App uses `Spacer()`, `52pt`, `18pt`, `32pt`, `Spacer()`, `.padding(.bottom, 44)` instead of Figma's uniform `53px` vertical gaps between all 5 elements.
* **Typography & Copy (`RootFlow.swift:140-161`):**
  * `"Welcome to"` (`Fraunces Bold 34pt #171717`) + `"Madhubani"` (`Fraunces Bold 36pt #C15023`, `tracking(-0.53)`): matches Figma (`leading-[45px]` not explicitly set).
  * Subtitle `"Enter a world where every line is a\nritual and every color is nature."` (`Fraunces Italic 20pt #525252`, `lineSpacing(6)`): matches copy and color (`lineSpacing(6)` approximates `leading-[32px]`; note explicit `\n` line break vs natural wrapping in Figma).
* **Divider Emblem (`RootFlow.swift:165-170`):** `64 × 1` `#52525280` lines + `24 × 24` `#C15023` shape match size/color, but `OnboardingFolkFlower` (`RootFlow.swift:202-215`) draws 6 overlapping circles whereas Figma `380:2357` uses a 5-petal lotus silhouette.
* **CTA (`RootFlow.swift:174-187` vs `70:481` `button`):** `"STEP INSIDE"` (`312 × 56`, `cornerRadius: 8`, `#C15023`, `2px` `black.opacity(0.3)`, `Fraunces SemiBold 14pt`, `tracking(1)`, white) matches Figma `70:481`.
* **Behavior:** `AppState.didFinishOnboarding` (`AppState.swift:7`) is not persisted to `UserDefaults`, so onboarding replays on every cold launch.

### 3.3 Journey Screen (`RoadmapView.swift` & `LevelData.swift` vs Figma `285:3481`: `253:208`, `282:2369`, `294:1312`)
* **Header (`RoadmapView.swift:49-77` vs `253:208`):**
  * `"Journey"` (`Fraunces Bold 32pt #000000`) and `"PROGRESS"` (`Fraunces 14pt #665C4B`, `tracking(1.12)`): match.
  * Percentage (`RoadmapView.swift:61-64`): App applies `.fontWeight(.bold)` (`Fraunces Bold 16pt #665C4B`), whereas Figma uses `Fraunces Regular 16pt #665C4B`.
  * Progress bar (`RoadmapView.swift:67-74`): App track is `#DDD5C8` spanning full `width - 40` (`~362pt` on `402pt`); Figma uses `352px` width on grey track.
  * **Header Divider:** App renders `Divider().opacity(0.2)` (`RoadmapView.swift:28`); Figma has **no divider** beneath the header.
* **Winding Road (`RoadmapView.swift:92-120`):** App draws 4 stacked strokes (`#7A4E2A` 30%, `#A0714F`, `#C49A6C` 55%, dashed `#7A4E2A` 18%) connecting 15 nodes bottom-to-top. Matches the overall S-curve concept.
* **Level Nodes (`RoadmapView.swift:152-245` vs `261:1260`, `253:208`, `282:2369`):**
  * **Size:** Rendered `levelCircle` image is `nodeSize + 45 = 117pt` vs Figma `108 × 108.663px`.
  * **Number Style:** App uses `Fraunces 24pt` (`#1A1A1A` unlocked, `#9E9990` locked); Figma uses `Fraunces Regular 32pt #000000` (and omits the number entirely on locked nodes).
  * **Color Mapping:** App cycles `((levelId - 1) % 6) + 1`: `1`=Pink, `2`=Purple, `3`=Blue, `4`=Green, `5`=Yellow, `6`=Red. Figma (`253:208`, `282:2369`) shows `1`=Pink, `2`=Purple, `3`=Red (`levelCircle6`), `5`=Blue (`levelCircle3`), `6`=Green (`levelCircle4`).
  * **Locked State (`RoadmapView.swift:187-211`):** App dims the colored asset (`saturation(0).opacity(0.55)`), keeps the level number visible, and adds a top-right `22 × 22` `#8A8480` circle with `lock.fill`. Figma uses `50%` opacity grey lotus (`Property 1=grey`) with a **centered** `22 × 22` `LockSimple` icon, **no** number, and **no** top-right badge.
  * **Completed State (`RoadmapView.swift:194-221`):** App adds an inner dashed circle (`dash: [4, 5]`) and a top-right `22 × 22` `#2A7A3B` green checkmark circle. Figma completed nodes (`1`, `2`) are clean colored lotus circles with **no** checkmark badge and **no** dashed inner ring.
  * **Active / Current Glow (`RoadmapView.swift:169-181`):** App renders a blurred `RadialGradient` (`#7A2E24`, `pulse` `@State` at line 164 is unused); Figma applies a warm `#9E5400` drop shadow.
* **Level Selection CTA (`RoadmapView.swift:229-243` vs `282:2369`, `265:1938` `small cta`):**
  * **Copy & Style:** App shows `"PLAY"` (`Fraunces 13pt`, `tracking(1.5)`, `#C8392B`, `.padding(.horizontal, 24).padding(.vertical, 8)`). Figma `265:1938` (`small cta`) shows `"Start"` (`81 × 38`, `#C15023`, `Fraunces SemiBold 16pt #F9F6F0`, `tracking(0.5)`).
  * **Navigation Target:** App pushes `DrawScreen` directly instead of Level Intro (`437:3007`).

### 3.4 Level Intro Screen (Missing in App vs Figma `285:3482` / `437:3007`)
* **Status:** **Completely missing** in `/Users/vedanshi/Madhubani/artform/`.
* **Missing Data Model Fields (`LevelData.swift`, `Models.swift`):** `LevelData.Level` only stores `id`, `title: "Level \(index)"`, `templateImageName: "l\(index)"`. It lacks:
  * Artwork motif titles (e.g., `"The Sturdy Elephant"` for Level 5, `"The mystic flower"` for Level 1)
  * Cultural/drawing prompt description (e.g., `"A sacred guardian. Study the bold outline and the repeating lotus saddle before you draw."`)
  * Difficulty rating (`1...5` dots), estimated time (`"25 min"`), and motif type (`"Animal"`).
* **Missing UI Elements (`437:3007`):**
  * Top header: `44 × 44` `#FFF7E7` circular back button (`388:1663` `back`, `1px #C9A96E` border, `CaretLeft`) + centered `"Level 5"` pill (`106 × 44`, `#FFF7E7`, `1px #C9A96E`, `Fraunces SemiBold 16pt #72200A`).
  * `362 × 364` artwork preview (`rounded-[12px]`, `8px #E3D2AC` border, multi-layer drop shadow).
  * Title (`Fraunces SemiBold 24pt #262626`) + italic description (`Fraunces Italic 16pt #72200A`, `leading-[20px]`).
  * 3 metadata cards (`gap-[20px]`, `#F5EDD6`, `1px #E3D2AC`, `rounded-[12px]`, `px-[20px] py-[12px]`): `DIFFICULTY` (5 `12×12` circles, `#F6BE3B` filled / `#0000001F` + `#B4885F` border unfilled), `TIME` (`"25 min"`), `MOTIF TYPE` (`"Animal"`).
  * Full-width `"NEXT LEVEL"` CTA (`70:481` `button`, `362 × 56`, `rounded-[8px]`, `#C15023`, `2px #0000004d` border, `Fraunces Bold 14pt` uppercase, `tracking-[1px]`).
  * Bottom `Navigation` bar (`Journey` active).

### 3.5 Level Draw Screen (`DrawScreen.swift`, `DrawShared.swift`, `CanvasView.swift` vs Figma `285:3482`: `274:831`, `388:2441`, `388:2908`, `388:3099`, `388:3231`, `280:1284`)
* **Top Bar (`DrawScreen.swift:85-117` vs `388:1663` `back`, `388:1691` `preview`, `265:1938` `small cta`):**
  * Back (`388:1663` `back`, `44 × 44` `#FFF7E7`, `1px #C9A96E`) and Preview thumbnail (`388:1691` `preview`, `44 × 44` `#FFF7E7`, `1px #C9A96E`) match dimensions/colors, though preview thumbnail has `.padding(6)` (`DrawScreen.swift:134`) instead of full-bleed circular crop as in Figma, and back uses SF Symbol `chevron.left` instead of `CaretLeft`.
  * `"Complete"` CTA (`265:1938` `small cta`, `106 × 44`, `#C15023`, `Fraunces SemiBold 16pt #F9F6F0`): matches dimensions/colors (Figma `274:835` uses `Source Serif Pro` here).
  * Header horizontal padding is `.padding(.horizontal, 16)` (`DrawScreen.swift:36`) vs Figma `px-[20px]`.
* **Mode Switcher & Assist Mode (`DrawScreen.swift:298-317, 340-349`, `DrawShared.swift:11-64`, `AssistEngine.swift:5-68`, `VisionTemplateProcessor.swift:6-89`, `CanvasEngine.swift:149` vs `271:2038`, `388:3099`):**
  * App uses `MTheme.paper` (`#F5EDD6`), `MTheme.border.opacity(0.4)` (`#C9A96E` vs Figma `1px #E3D2AC`), `MTheme.selectedFill` (`#F0D9A8`), `MTheme.accent` (`#C15023`), inactive `#665C4B`.
  * Icons use `13pt` SF Symbols (`"hand.draw"`, `"sparkles"`) instead of `20 × 20` `HandPointing` / `Sparkle`.
  * **State bug & one-way latch (`DrawScreen.swift:17-19, 340-349`):** `selectedTab` defaults to `.draw`, while `assistOn` and `symmetryOn` default to `true`, so Assist/Symmetry are active while `"Draw"` is highlighted until toggled. Tapping `.assist` in `applyTab(_:)` (`DrawScreen.swift:340-349`) sets `symmetryOn = false` with no UI control to re-enable symmetry.
  * **Dead `AssistEngine` & `VisionTemplateProcessor`:** `AssistEngine` (`AssistEngine.swift:5-68`) and `VisionTemplateProcessor` (`VisionTemplateProcessor.swift:6-89`) are completely unwired/unused; Assist mode only toggles `stabilizerOn` (`lowPassSmooth(alpha: 0.22)` in `CanvasEngine.swift:149`) with no contour snapping.
* **Zoom HUD (`DrawScreen.swift:218-261` vs `378:1585`, `388:3231`):**
  * App shows `[- 1.0× +]` inside a small `.ultraThinMaterial` capsule (`MTheme.border.opacity(0.35)` border, `monospaced` `15pt` with `×` suffix).
  * Figma (`378:1585`) specifies a `353 × 48` pill (`#FFF7E7`, `1px #E4D4BA`, `rounded-[37px]`, `px-[28px] py-[12px]`, `gap-[16px]`) containing `Minus` (`20×20`), `"1.5"` (`Fraunces Regular 20pt #1A1009`, **no `×`**), `Plus` (`20×20`), and a **`184px` horizontal slider** (`6px` `#7878803D` track, `24 × 24` white circular knob).
* **Canvas Area & Vertical Spacing (`DrawScreen.swift:34, 183-216` vs `274:831`):**
  * Outer `VStack(spacing: 24)` (`DrawScreen.swift:34`) is **2× wider** than Figma's `gap-[12px]`, leaving less vertical space for the canvas, and canvas horizontal padding is `.padding(.horizontal, 16)` (`DrawScreen.swift:187`) vs Figma `px-[20px]`.
  * Background card uses `MTheme.paper` (`#F5EDD6`, `RoundedRectangle(cornerRadius: 22)` at `DrawScreen.swift:185`) with an inner `CanvasView` clipped to `RoundedRectangle(cornerRadius: 18)` (`DrawScreen.swift:209`), instead of Figma's `#FBFCF8` `rounded-[12px]`.
  * Aspect ratio forced to `1.0` (`square`) vs Figma's flexible `362 × 407` vertical canvas.
  * Template overlay opacity is `0.12` (`DrawScreen.swift:201`) vs Figma `0.20` (`20%`).
* **Bottom Layout & Overlap (`DrawScreen.swift:53-54`):** `bottomArea` only pads `16pt` from the bottom edge, causing `FloatingToolbar` to overlap `RootTabs`'s `Navigation` bar (`64pt + 12pt`). In Figma, the `VStack` (`px-[20px] gap-[12px]`) keeps the toolbar cleanly above `Navigation` (`y = 775`).
* **Tool Wiring & Flood-Fill Bugs (`DrawScreen.swift:265-292, 370, 378`, `CanvasView.swift:133-151`):**
  * `DrawScreen`'s `activeTool` binding maps `.eraser` to `.brush` on `get` and `break` on `set`. Additionally, `CanvasUIView.touchesMoved`/`touchesEnded` only process `activeTool == .brush`, so Eraser has no drawing implementation.
  * `DrawScreen` has no `.onChange(of: fillPattern)` handler and leaves `store.config.pattern = .dots` hardcoded.
  * **Template ignored on flood fill (`DrawScreen.swift:370`):** `DrawScreen.configureEngine()` sets `store.config.boundaryIncludesTemplate = false`, so Bucket (`PaintBucket`) and Pattern (`PaintBrushBroad`) fills ignore level template outlines (`l1`–`l15`) and only stop at user-drawn ink.
* **Template Preview Modal (`DrawScreen.swift:143-181` vs `280:1284`):**
  * Scrim is `45%` black vs Figma `60%` black.
  * Image is `maxWidth/maxHeight: 300`, wrapped inside a `MTheme.paper` card (`padding(20)`, `cornerRadius: 22`, `1px` `#C9A96E` border) vs Figma's full-bleed `362 × 362` `rounded-[12px]` image with no card padding/border.
  * Caption shows only `"Level \(levelId)"` in `Georgia-BoldItalic 16pt` `MTheme.paper.opacity(0.8)` vs Figma `"Level 11"` (`24pt` bold) + `"The Sturdy Elephant"` (`18pt` regular) in `#F0D9A8`.
  * Close button is `38 × 38` `MTheme.paper` vs Figma `42 × 42` `#FFF7E7`.

### 3.6 Level Completion Screen (`DrawScreen.swift` `LevelCompleteSheet` vs Figma `394:2975`: `355:1479`, `418:2813`)
* **Presentation Mode & Detent Overflow (`DrawScreen.swift:75-82, 394-460`):** Presented as a `.sheet` with `.presentationDetents([.medium])` (`~437pt`) and `.presentationCornerRadius(28)` (covering only half the screen and hiding `Navigation`), which crowds/clips the `~570pt+` `VStack(spacing: 20)` layout (`DrawScreen.swift:394-460`). Figma (`394:2975`: `355:1479`, `418:2813`) is a **full-screen** view with `backg-2 1` and the bottom `Navigation` bar (`Journey` active).
* **Header & Subtitle (`DrawScreen.swift:395-408`):**
  * `"Completed"` (`Fraunces Bold 37pt #C15023`) and `"Level \(levelId)"` (`Fraunces Bold 24pt #72200A`) match.
  * Second line in app says `"Artwork saved to Gallery"` (`Fraunces 18pt #72200A`) instead of the level motif name (e.g., `"The mystic flower"`, `Fraunces Regular 22pt #72200A`).
* **Artwork Preview (`DrawScreen.swift:410-423`):** `maxWidth: 260, maxHeight: 260` (vs `362 × 362` in Figma), `#FBFCF8`, `rounded-[12px]`, `8px #E3D2AC` border.
* **Reflection Input (`DrawScreen.swift:425-440`):**
  * Placeholder `"Write your thoughts about your artwork…"` matches Figma, but uses `Fraunces 13pt` regular instead of `12pt` italic (`#665C4B`), entered `TextField` text (`DrawScreen.swift:428`) uses `#665C4B` instead of `#72200A`, and the icon uses SF Symbol `"pencil"` (`16pt`) instead of `20 × 20` `PencilSimple`.
  * **Persistence gap:** `@State private var reflectionNote` is discarded on dismiss — never saved to `Artwork` or Core Data (`PersistenceController.swift`).
* **CTA & Progression (`DrawScreen.swift:319-338, 442-456` vs `70:481` `button`):**
  * Button text is `"BACK TO JOURNEY"` and calls `dismiss()` instead of Figma's `"NEXT LEVEL"` (which would advance to the next level).
  * `handleComplete()` updates `app.completedLevels` / `app.unlockedLevel` in `UserDefaults`, bypassing `AppState.completeLevel(_:image:)` (`AppState.swift:57-70`), so `ProgressStore.markCompleted` / Core Data `LevelProgressEntity.isCompleted` is never updated.

### 3.7 Free Draw / Create Screen (`FreeDrawView.swift` vs Figma `388:5742`: `388:5743`, `388:5786`)
* **Header (`FreeDrawView.swift:57-89` vs `265:1938` `small cta`):** `"Create"` (`Fraunces Bold 32pt`) + `"Save"` capsule (`#C15023`, `Fraunces SemiBold 16pt #F9F6F0`, flexible `.padding(.horizontal, 20).padding(.vertical, 10)` at `FreeDrawView.swift:83-85` vs `265:1938` fixed `106×44`/`81×38` small CTAs and Figma `Free Draw` `388:5743` `px-[20px] py-[8px]`, `rounded-[33px]`). Header uses `.padding(.horizontal, 16)` (`FreeDrawView.swift:88`) vs Figma `px-[20px]`. Tapping `"Save"` also gives no visual confirmation toast, sheet, or tab transition.
* **Duplicate `NavigationStack` (`FreeDrawView.swift:55`):** Wraps body in `NavigationStack` even though `RootTabs` (`RootFlow.swift:60-63`) already wraps `FreeDrawView()` in `NavigationStack`.
* **Canvas, Mode Switcher, Assist & Zoom HUD (`FreeDrawView.swift:10-16, 100-125, 176-251`):** Same differences as `DrawScreen`: `#F5EDD6` (`MTheme.paper`) `RoundedRectangle(cornerRadius: 22)` (`FreeDrawView.swift:101`) with inner `CanvasView` `RoundedRectangle(cornerRadius: 18)` (`FreeDrawView.swift:118`) and `.padding(.horizontal, 16)` (`FreeDrawView.swift:103`) instead of `#FBFCF8` `rounded-[12px]` `px-[20px]` `362 × 407`; `mode_sb` uses SF Symbols, initial `assistOn = true`/`symmetryOn = true` desync with `.draw`, `AssistEngine`/`VisionTemplateProcessor` are unused, and tapping `.assist` latches `symmetryOn = false` (`FreeDrawView.swift:242-251`) with no UI control to re-enable it; `zoomHUD` lacks the `184px` slider and uses `.ultraThinMaterial` + `monospaced` `15pt` `×`.
* **Toolbar Bottom Padding & Vertical Spacing (`FreeDrawView.swift:56, 139-141`):** Applies `.padding(.bottom, 84)` and `.padding(.bottom, 16)` (`100pt` total), avoiding the `RootTabs` collision seen in `DrawScreen`, though `VStack(spacing: 24)` (`FreeDrawView.swift:56`) is **2× wider** than Figma's `gap-[12px]`, leaving less vertical space for the canvas.
* **Non-Functional Eraser (`FreeDrawView.swift:33`, `CanvasView.swift:139-151`):** Eraser is also non-functional in `FreeDrawView` — `FreeDrawView.swift:33` sets `tool = .eraser`, but `CanvasUIView` (`CanvasView.swift:139-151`) only tracks `activeTool == .brush`, and `CanvasEngine` lacks erase strokes.
* **Pattern Engine Limitation (`FreeDrawView.swift:44-49`, `CanvasEngine.swift:6-8`):** `Waves` and `Checks` in `FillPattern` fall back to `.dots` because `CanvasEngine.PatternKind` only supports `.dots, .stripes, .crosshatch`.

### 3.8 Shared Drawing Toolbar, Popovers & Palette (`ToolBar.swift`, `MTheme.swift` vs Figma `282:1390`: `278:1575`, `326:1716`)
* **Main Toolbar (`ToolBar.swift:123-222` vs `278:1575`):**
  * **Extra Collapse Feature:** App adds a vertical divider + `chevron.left` button (`ToolBar.swift:167-176`) that shrinks the bar into `collapsedPill` (`ToolBar.swift:183-199`). Figma `278:1575` has **7 controls** (`PaintBrush`, `PaintBucket`, `PaintBrushBroad`, `Eraser`, Color Swatch, `ArrowUUpLeft`, `ArrowUUpRight`) and **no collapse button**.
  * **Dimensions, Border & Invalid SF Symbol:** Figma `362 × 52`, `rounded-[36px]`, `#F5EDD6`, `1px #E3D2AC`, `p-[4px]`, active item `rounded-[25px]` (`p-[12px]`). App uses `MTheme.border` (`#C9A96E`) border, `toolbarHeight` `64pt` constant, `40 × 40` buttons with `RoundedRectangle(cornerRadius: 9)` active highlight, and SF Symbols instead of custom vector icons — including `"paint.bucket.classic"` (`ToolBar.swift:131, 218`), which is **not a standard SF Symbol name** (risking a missing bucket icon on iOS).
  * **Interaction, Dismissal & Tooltips:** Brush and Pattern menus only open on **0.4s long-press** (`ToolbarButton` line 447), whereas Figma implies tap/active popover selection. `VerticalMenu` (`ToolBar.swift:376`) declares `let onDismiss: () -> Void` without ever calling it, and neither `VerticalMenu` nor `PalettePanel` implements tap-outside dismissal. App also renders undocumented hover-style text tooltips (`ToolBar.swift:464-482`).
* **Brush Popover (`ToolBar.swift:3-21, 72-88, 373-419` vs `319:1803`):**
  * Width `160pt` vs `171px`; corner radius `14pt` vs `12px`.
  * Row order: App lists `Single`, `Double`, `Single Wavy`, `Double Wavy`; Figma lists `Double`, `Single`, `Single wavy`, `Double wavy`.
  * Typography & Colors: App uses `Georgia 13pt` (`#1A1009` unselected, `MTheme.selectedFill` `#F0D9A8` selected); Figma uses `Fraunces 12pt` (`#72200A` unselected, `#C15023` bold + `#D6A8002E` fill selected).
* **Pattern Popover (`ToolBar.swift:23-35, 90-106` vs `388:5796`):**
  * App rows: `Dots`, `Stripes`, `Crosshatch`, `Waves`, `Checks` with SF Symbols (`circle.grid.3x3.fill`, `line.diagonal`, `grid`, `water.waves`, `checkerboard.rectangle`).
  * Figma rows (`388:5796`): `Double`, `Single`, `Crosshatch`, `Waves`, `Checks` with custom geometric icons.
* **Color / Palette Popover (`ToolBar.swift:252-364`, `MTheme.swift:77-149` vs `388:3026`, `388:2908`):**
  * **Layout:** App renders a `230pt`-wide panel with a horizontal `ScrollView` of `ThemeChip` pills (`Georgia 11pt`) above a divider and a 6-column `LazyVGrid` of 10–11 `28 × 28` swatches. Figma renders a compact `171px`-wide `rounded-[12px]` `#F5EDD6` (`1px #C9A96E`) card with **4 stacked rows** — each row has the theme label (`Fraunces 12pt`) on the left and **4 `18 × 18` swatches** (`84 × 18`) on the right.
  * **Theme Names & Swatches:** App defines `Classic` (11 colors), `Earthy` (10), `Indigo` (10), `Festive` (11). Figma defines `Ember`, `Festive`, `Nature`, `Regal` (4 swatches each).

### 3.9 Gallery List & Empty State (`GalleryViews.swift` `GalleryView` vs Figma `285:3486`: `253:252`, `378:1873`, `393:2747`)
* **Header (`GalleryViews.swift:98-106`):** Uses `.navigationTitle("Gallery")`, `.navigationBarTitleDisplayMode(.inline)`, and `.toolbar { ToolbarItem(placement: .principal) ... }`, centering `"Gallery"` in the system nav bar. Figma (`253:252`, `378:1873`) uses a **left-aligned** `"Gallery"` (`Fraunces Bold 32pt #000000`, `p-[20px]`), consistent with `RoadmapView` and `FreeDrawView`.
* **Empty State (`GalleryViews.swift:12-34` vs `378:1873`):**
  * Copy (`"Your Canvas is Waiting"` `Fraunces Bold 24pt #121212` `tracking(-0.44)` and `"Complete a level to hang your first artwork here. Every master began with a single line."` `Fraunces Italic 16pt #72200A` `tracking(0.48)`) matches Figma accurately.
  * **Asset defect:** `emptyGallery.png` (`677 × 369`) has large white sidebars baked into the PNG inside the `263 × 250` frame; Figma displays only the cropped square illustration.
* **Populated List (`GalleryViews.swift:36-95` vs `253:252`, `393:2747` `gallery cards`):**
  * **Card surface (`GalleryViews.swift:82-88` vs `393:2747`):** App uses `#FFF7E7`, `cornerRadius: 18`, `1px #E3D2AC` border, `padding(12)`, `padding(.horizontal, 16)`. Figma uses `#FBFCF8`, `rounded-[8px]`, `p-[10px]`, **no border**, `px-[20px]`.
  * **Thumbnail:** `84 × 84` (`cornerRadius: 16`) vs Figma `72 × 72` (`rounded-[4px]`).
  * **Typography & Date Format (`GalleryViews.swift:57-64`):** Title is `Fraunces Bold 18pt #1A1009` (`MTheme.ink`) vs Figma `Fraunces SemiBold 20pt #171717`; date is `Fraunces Regular 14pt #665C4B` using `.formatted(date: .abbreviated, time: .shortened)` (`GalleryViews.swift:62`, e.g., `"Mar 5, 2026..."`) vs Figma `Fraunces Regular 13pt #72200A` day-first `"5 March 2026 1:55 PM"`.
  * **Trailing Actions:** App shows only a single `trash` SF Symbol (`MTheme.accent.opacity(0.85)`); Figma shows either 3 colored icons (`ShareFat` green, `DownloadSimple` blue, `Trash` dark) or `DotsThreeOutlineVertical` (`24×24`, `#72200A`).
  * **Bottom Scroll Padding:** `.padding(.bottom, 16)` (`GalleryViews.swift:93`) leaves the bottom card partially obscured by the `64pt + 12pt` floating `Navigation` bar.

### 3.10 Gallery Artwork Detail (`GalleryViews.swift` `ArtworkDetailView` vs Figma `285:3486` / `253:254`)
* **Back Button (`388:1663` `back`):** Uses default system `NavigationStack` back button instead of Figma's floating top-left `42 × 42` `#FFF7E7` circular button (`CaretLeft`).
* **Artwork Card (`GalleryViews.swift:123-163`):**
  * Card uses `#FBFCF8`, `rounded-[12px]`, `1px #E3D2AC` border with `padding(16)` on an image that has **unrounded corners** (`GalleryViews.swift:125-136`). Figma uses `#FBFCF8`, `rounded-[8px]`, `p-[16px]`, **no border**, with `rounded-[8px]` on the image.
  * **Action Bar:** App floats a `#FFF7E7` bordered `Capsule` (`1px #E3D2AC`, `.padding(14)`) with `ShareLink` (`square.and.arrow.up`) and `Delete` (`trash`). Figma uses a `#FBFCF8` bottom-right notched tab (`rounded-tl-[14px]`, `p-[12px]`, `gap-[20px]`) with **3 actions** (`ShareFat`, **`DownloadSimple`**, `Trash`). Save-to-Photos (`DownloadSimple`) is missing in the app.
* **Title & Date Card (`GalleryViews.swift:165-182`):**
  * App uses `#FFF7E7`, `rounded-[12px]`, `1px #E3D2AC` border, `Fraunces Bold 24pt #1A1009`, date `14pt #665C4B` formatted via `.formatted(date: .long, time: .shortened)` (`GalleryViews.swift:171`, e.g., `"March 5, 2026..."`).
  * Figma uses `#FBFCF8`, `rounded-[8px]`, **no border**, `Fraunces Bold 28pt #262626`, date `Fraunces Regular 16pt #72200A` day-first `"5 March 2026 at 1:55 PM"`.
* **Missing Reflection Quote Card (`Models.swift:20-28`, `PersistenceController.swift:32-40`, `GalleryViews.swift`):**
  * Figma `253:254` includes a 3rd `#FBFCF8` card (`rounded-[8px]`, `p-[16px]`, no border) showing the saved reflection quote in `Fraunces Italic 16pt #72200A` (`tracking-[0.32px]`). Neither `Artwork` nor `ArtworkEntity` stores a reflection string, and `ArtworkDetailView` omits this card entirely.

---

## 4. Prioritized Findings Checklist

| Severity | Screen / Area | Summary of Difference / Defect | Code & Figma References |
| :--- | :--- | :--- | :--- |
| **High** | Level Intro | Entire Level Intro screen and level metadata (motif title, description, difficulty, time, motif type) are missing; `"PLAY"` jumps straight to `DrawScreen`. | `RoadmapView.swift:230-233`, `LevelData.swift:3-22`, `Models.swift:8-13` vs Figma `285:3482` (`437:3007`), `388:1663`, `70:481` |
| **High** | Level Draw (`DrawScreen`) | `FloatingToolbar` overlaps with `RootTabs` floating `Navigation` bar due to `.padding(.bottom, 16)` (vs `84+16` in `FreeDrawView`). | `DrawScreen.swift:53-54`, `RootFlow.swift:46-102` vs Figma `285:3482` (`274:831`) |
| **High** | Level Draw, Free Draw & Canvas Engine | Eraser is non-functional in both `DrawScreen` (`case .eraser: break`) and `FreeDrawView` (`FreeDrawView.swift:33`, `CanvasUIView` only tracks `.brush`, `CanvasEngine` lacks erase strokes); `DrawScreen` ignores `fillPattern` and sets `boundaryIncludesTemplate = false` (Bucket/Pattern fills ignore `l1`–`l15` templates); `Waves`/`Checks` fall back to `.dots`. | `DrawScreen.swift:266-283, 370, 378`, `FreeDrawView.swift:33, 44-49`, `CanvasView.swift:139-151`, `CanvasEngine.swift:6-8, 47-58` vs Figma `282:1390` (`278:1575`), `388:5796` |
| **High** | Assist Mode & Dead Engines | `AssistEngine` and `VisionTemplateProcessor` are completely unused/unwired (`stabilizerOn` only runs `lowPassSmooth(alpha: 0.22)` with no contour snapping); `selectedTab` initializes to `.draw` while `assistOn`/`symmetryOn` are `true`; tapping `.assist` sets `symmetryOn = false` with no UI to re-enable it. | `AssistEngine.swift:5-68`, `VisionTemplateProcessor.swift:6-89`, `CanvasEngine.swift:149`, `DrawScreen.swift:17-19, 340-349`, `FreeDrawView.swift:10-15, 242-251` vs Figma `285:3482` (`388:3099`), `271:2038` |
| **High** | Level Completion | Presented as `.medium` `.sheet` (`~437pt`, crowding/clipping the `~570pt+` `VStack(spacing: 20)`) instead of full-screen with `Navigation`; CTA says `"BACK TO JOURNEY"` instead of `"NEXT LEVEL"`; misses motif subtitle; `#665C4B` input text vs `#72200A`; drops `reflectionNote`; bypasses `AppState.completeLevel` (Core Data `isCompleted`). | `DrawScreen.swift:75-82, 319-338, 382-462` vs Figma `394:2975` (`355:1479`, `418:2813`), `70:481` |
| **High** | Gallery Detail & Models | Missing 3rd Reflection Quote card (`Artwork`/`ArtworkEntity` lack reflection field) and missing `DownloadSimple` (save image) action; missing `388:1663` back button; title/date card is `#FFF7E7` bordered and detail image card adds `1px #E3D2AC` border with unrounded image corners; `.long` date format vs day-first. | `GalleryViews.swift:123-183`, `Models.swift:20-28`, `PersistenceController.swift:32-40` vs Figma `285:3486` (`253:254`), `388:1663` |
| **High** | Shared Toolbar & Color Popover | `PalettePanel` (`230pt` scrolling tabs, 10–11 swatches, `Classic`/`Earthy`/`Indigo`/`Festive`) differs completely from Figma's `171px` 4-row card (`Ember`/`Festive`/`Nature`/`Regal`, 4 swatches each). Toolbar adds collapse button, uses invalid SF Symbol `"paint.bucket.classic"`, requires `0.4s` long-press for submenus, and `VerticalMenu.onDismiss` / tap-outside dismissal are unwired. | `ToolBar.swift:41-222, 252-419`, `MTheme.swift:77-149` vs Figma `282:1390` (`278:1575`, `326:1716`), `388:3026`, `319:1803`, `388:5796` |
| **Medium** | Zoom HUD (`DrawScreen` & `FreeDrawView`) | Missing `184px` interactive slider; uses `.ultraThinMaterial` and monospaced `15pt` `"1.0×"` instead of `#FFF7E7` `#E4D4BA`-bordered pill with `Fraunces 20pt` `"1.5"`. | `DrawScreen.swift:218-261`, `FreeDrawView.swift:176-219` vs Figma `378:1585`, `388:3231` |
| **Medium** | Journey (`RoadmapView`) | Locked nodes show numbers + top-right lock badge instead of centered lock without numbers; completed nodes add dashed ring + green checkmark; `"PLAY"` (`#C8392B`) instead of `"Start"` (`#C15023`, `81×38`); `levelCircle` color order & header divider mismatch. | `RoadmapView.swift:28, 61-74, 169-243` vs Figma `285:3481` (`253:208`, `282:2369`, `294:1312`), `261:1260`, `265:1938` |
| **Medium** | Gallery List & Empty State | `"Gallery"` title is centered in nav bar instead of left-aligned; `emptyGallery.png` has baked-in white sidebars; list cards are `#FFF7E7` bordered (`84×84` thumb) instead of borderless `#FBFCF8` (`72×72` thumb); `.abbreviated` date vs day-first; missing bottom scroll inset above `Navigation`. | `GalleryViews.swift:12-107`, `emptyGallery.png` vs Figma `285:3486` (`253:252`, `378:1873`), `393:2747` |
| **Medium** | Canvas Card, Spacing & Template Opacity | Canvas card uses `#F5EDD6` (`MTheme.paper`) `1:1` square (`cornerRadius: 22` / inner `18` vs `rounded-[12px]`), `.padding(.horizontal, 16)` vs `px-[20px]`, and `VStack(spacing: 24)` (`2×` wider than `gap-[12px]`); template overlay is `12%` opacity instead of `20%`. | `DrawScreen.swift:34, 36, 183-216`, `FreeDrawView.swift:56, 88, 100-125` vs Figma `285:3482` (`274:831`), `388:5742` (`388:5743`) |
| **Medium** | Design System & Fonts | `MFonts.make` ignores `weight` for `Fraunces` and omits `SOFT 0`/`WONK 1` axes; `Georgia` & `SF Mono` still used in `DrawScreen` preview modal, zoom HUD, `ThemeChip`, and `VerticalMenu`. | `MTheme.swift:46-75`, `DrawScreen.swift:165, 233`, `ToolBar.swift:313, 388, 466` vs Figma `254:382` |
| **Medium** | Iconography | SF Symbols (plus invalid `"paint.bucket.classic"`) used across `RootTabs`, `mode_sb`, `FloatingToolbar`, `VerticalMenu`, `GalleryView`, `ArtworkDetailView`, and `LevelCompleteSheet` instead of custom Figma/Phosphor icons (e.g. `'A'`-in-circle `PencilCircle`, `HandPointing`, `PaintBrushBroad`, `ShareFat`, `DownloadSimple`). | `RootFlow.swift:39-43`, `DrawShared.swift:21-26`, `ToolBar.swift:13-35, 125-175, 218`, `GalleryViews.swift:73, 140-149` vs Figma `282:1390` (`271:4534`, `278:1575`), `253:252` |
| **Low** | Onboarding & Persistence | `didFinishOnboarding` is not persisted across launches; Welcome screen uses `52/18/32pt` gaps instead of uniform `53px` and a 6-petal `OnboardingFolkFlower` instead of 5-petal lotus; Loader uses `200×200` Lottie (plus `1.6s` inter-level loader) vs `276×276` static lotus. | `AppState.swift:7`, `RootFlow.swift:138-215`, `LoaderScreen.swift:40-65` vs Figma `380:2177` (`380:2178`, `380:2357`), `70:481` |
| **Low** | Free Draw (`FreeDrawView`) & Small CTAs | Nested `NavigationStack` inside `RootTabs`'s `NavigationStack`; `"Save"` button (`FreeDrawView.swift:83-85` flexible `20×10` padding vs `265:1938` `106×44`/`81×38` small CTAs) lacks user feedback; `Brush` popover order is `Single, Double, ...` instead of `Double, Single, ...`. | `FreeDrawView.swift:55, 63-86`, `DrawScreen.swift:104-113`, `ToolBar.swift:3-12` vs Figma `388:5742` (`388:5743`), `265:1938`, `319:1803` |
| **Low** | Template Preview Modal & Top Bar | `45%` scrim (vs `60%`), `300×300` padded `MTheme.paper` card (vs `362×362` full-bleed), `38×38` close button (vs `42×42`), missing motif subtitle (`"The Sturdy Elephant"`); `templateThumbnail` has `.padding(6)` inside `44×44` circle. | `DrawScreen.swift:119-181` vs Figma `280:1284`, `388:1691` (`preview`), `388:1663` (`back`) |
