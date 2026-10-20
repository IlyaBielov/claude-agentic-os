# ISTL-7708 · specs.red — round 1 (step 1: single sprite + app-icon)

Combined red run: `fe-check.sh ISTL-7708 test` (warm runner), 3 files · **6 red / 15 green** · 2026-10-14

## src/app/shared/ui/icon/icon.component.spec.ts (NEW, spec-author 1)
| Scenario | it | Result | Red reason |
|---|---|---|---|
| Icon URL is the single sprite plus the symbol fragment | should point the use element at the single sprite plus the symbol fragment | 🔴 | assertion: `'/assets/icons/icons.svg?ts=20261006#wallet'` does not match `/icons[-.\w]*\.svg#wallet$/` |
| Icon URL is the single sprite plus the symbol fragment | should carry no cache-busting query and no sprite stem other than icons | 🔴 | assertion: href contains `?ts=` |
| A `file` binding is rejected by the compiler | should reject it with Can't bind to 'file' | 🔴 | assertion: createComponent did not throw (`file` is still an input). JIT under TestBed raises NG0303 with `errorOnUnknownProperties: true` — the runtime twin of NG8002, same message |
| Size drives the svg box, 24 by default | should default the svg box to 24 by 24 · should drive the svg box from size | 🟢 ×2 | characterization of kept behavior — green by design, a regression guard |
| Inner svg is hidden from assistive tech | should hide the inner svg from assistive tech and the tab order | 🔴 | assertion: `aria-hidden` is null |

## src/app/pages/leads/leads-list/partnership-manager-banner/partnership-manager-banner.component.spec.ts (+1 it, spec-author 2)
| Scenario | it | Result | Red reason |
|---|---|---|---|
| Partnership banner help icons come from the sprite | should render settings, file-text and target through app-icon from the sprite, with no lucide-icons reference | 🔴 | assertion: `expected [] to have a length of 3` — no `app-icon` hosts yet (raw `<use xlink:href=…lucide-icons.svg>`) |
| Converted partnership-banner help icons stay hidden from AT | existing :106-119, untouched | 🟢 | existing behavior; must stay green through the conversion |

## src/app/core/components/sidebar/sidebar-menu/sidebar-menu.component.spec.ts (1 assertion changed, spec-author 3)
| Scenario | it | Result | Red reason |
|---|---|---|---|
| Icon comes from the single sprite | should render the «Create support ticket» icon from the `issue-create` symbol in the single sprite | 🔴 | assertion: `'/assets/icons/menu-icons.svg?ts=20261006#issue-create'` does not match `/icons[-.\w]*\.svg#issue-create$/` |

Remaining green in these files (15 total): the 2 size characterizations, the banner's and the sidebar's existing specs.
No spec errored on setup. The sprite `.svg` module is not imported anywhere (the loader lands at Implement); URLs are asserted by pattern.
