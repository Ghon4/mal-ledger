# NUMBERS.md

Every constant chosen for this ledger, and why not half of it.

| Constant | Value | Why this value / why not half |
| --- | --- | --- |
| AED scale | 2 decimal places (fils) | UAE dirham legal tender subdivision; half (1 dp) would mis-round fils. |
| BHD scale | 3 decimal places | Bahraini dinar subdivision; 2 dp would lose a fils. |
| Overdraft fee | AED **25.00** | Specified by the brief. Half (12.50) is not the product fee. |
| Interest rate | **0.04% per day** = 4 / 10_000 | Specified. Half (0.02%) would under-accrue; stored as integers, never `0.0004` as double. |
| Interest method | Cumulative half-up | Daily = round(cum_today) − round(cum_yesterday); capitalised = round(total exact). Guarantees exact sum without a last-day plug. |
| BHD 10.000 / 3 | **3.334 + 3.333 + 3.333** | Integer fils split: 10000 = 3334+3333+3333. Each 3.334 would sum to 10.002 (wrong). |
| Window | Days **1–6** | Specified. |
| `kFeeReversalEnabled` | **true** | Erroneous posting (E7→E9) should refund fees under consumer-protection rationale; flag lets defense flip to keep-fee. |
| Auth-A hold | 200.00 | Scenario. |
| Auth-A settle | 185.00 | Partial; remainder 15.00 released (not half-settled as 100). |
| Auth-B hold | 90.00 | Scenario; declined at −205 available. |
| Capitalisation day | End of Day **6**, single credit | Specified; not daily capitalisation (would change restated interest identity). |

## Worked ACC-001 restated interest (fils)

Closings: 25000, 25000, 65000, 46500, 46500, 46500  
Exact daily: 10, 10, 26, 18.6, 18.6, 18.6 → cum 101.8  
Rounded dailies: 10, 10, 26, 19, 18, 19 → sum **102** = capitalised **1.02 AED**

## Worked ACC-002

Days 5–6 closing 10000 fils → 4 + 4 = **8** fils = **0.008 BHD**
