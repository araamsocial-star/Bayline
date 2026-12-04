# BAYLINE — Monetization & Go-to-Market

## 1. Positioning

- **Comps:** sandbox crime games on mobile skew premium ($3–10) or F2P-with-IAP; Steam indie open-world sits $10–20.
- **Differentiators:** stylized art (cheap to produce, distinct), mobile-first controls, persistent consequence systems, short-session mission design.

## 2. Recommended model: Premium + optional cosmetics IAP

| Platform | Price | Notes |
|---|---|---|
| Google Play / App Store (later) | $4.99–6.99 | one-time unlock; demo/first-district free |
| Steam | $9.99–14.99 | with achievements + cloud saves |
| Itch.io | pay-what-you-want (min $4.99) | wishlist/community builder |

Optional IAP (mobile only, **never pay-to-win**):
- Cosmetic packs (vehicle liveries, outfits) $1.99–3.99
- "Supporter" bundle (radio tracks + cosmetics) $4.99
- Optional rewarded ads: double courier payout for one job — never forced, never mid-mission

## 3. Revenue math (conservative)

| Scenario | Units yr 1 | Blended price | Net (after 30% store cut) | Revenue |
|---|---|---|---|---|
| Flop | 3,000 | $6 | $4.20 | ~$12.6k |
| Niche hit | 30,000 | $7 | $4.90 | ~$147k |
| Breakout (press/creator luck) | 150,000 | $8 | $5.60 | ~$840k |

Steam wishlist targets for launch: 7–10k wishlists ≈ mid-table visibility.
Mobile: featuring is won by polish + small install size (<400 MB target) + 60s-to-fun onboarding.

## 4. Store checklist

- [ ] Steam page with trailer (60–90 s: driving, chase, heist, night city)
- [ ] Google Play listing: 5 screenshots, 30 s video, content rating questionnaire (violence: fantasy/mild)
- [ ] Privacy policy URL (required by both stores; Godot collects nothing by default)
- [ ] Data safety form: "no data collected" (valid for offline premium build)
- [ ] Ratings: PEGI 16 / ESRB T plan (violence, language)

## 5. Marketing beats

1. Devlog thread (Reddit r/godot + r/AndroidGaming) from vertical slice — this build **is** that slice
2. GIF-first social: neon nights, police chases, knockdown physics
3. Press kit: build + fact sheet + founder story ("solo/tiny team open world")
4. Steam Next Fest demo = the first district, 20 minutes
5. Launch window: avoid Rockstar/AAA months entirely

## 6. Anti-patterns to avoid

- No loot boxes, no energy timers, no mid-mission interstitials
- No data collection in the premium build (saves are local; cloud saves via platform services only)
- No licensed music without written agreements — all audio in this repo is original/procedural
