# 海洋 卡通風格001

macOS 動態桌布與螢幕保護程式。動畫本體是單檔 `ocean.html`（WebGL2；生物用 Canvas 2D 烘成圖集，每幀只送位置與相位給著色器），`main.swift` 把它鋪成桌布，`saver/` 是螢幕保護程式。`main.swift` 裡的 `vars` 清單順序必須和 `ocean.html` 的 `VARS` 一致。

## Code Review Rules

- Only leave inline review comments for reproducible P0/P1 defects: wrong data, broken main flow, security/privacy, schema or migration errors, CI failures. Do not open inline threads for P2 (naming, wording, hygiene, optional refactors); mention them in the review summary only.
- Flag only problems introduced by this diff; pre-existing issues and hypothetical edge cases outside the repo's stated scope must not be flagged.
- Do not flag formatting, lint, or test-style issues; CI owns those.
- No over-engineering: when you do flag a confirmed P0/P1, the suggested fix must be subtractive first — delete the offending path, or converge on the existing single source of truth. Proposing another guard, flag, fallback, or abstraction layer is a last resort and must say why the subtractive fix is impossible.
