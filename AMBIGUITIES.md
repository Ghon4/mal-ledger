# AMBIGUITIES.md

Near-empty would be a fail. Each item: ambiguity → resolution.

1. **Fee when a fee-bearing day later turns positive**  
   Append `OVERDRAFT_FEE_REVERSAL` linked to the fee id when `kFeeReversalEnabled` (default true). Never delete/edit the fee.

2. **Criterion 6 “return to pre-E7”**  
   Rejected. Net balances return; append-only history, Auth-B’s DECLINED decision, and as-known Day 5 (−230.00) do not. “Net returns, history doesn’t.”

3. **Interest on restated vs as-known**  
   Capitalisation uses final restated value-dated closings. As-known daily interest is observational only.

4. **Making rounded dailies sum to capitalised**  
   Cumulative half-up on exact rationals (`balance_minor * 4 / 10000`). No remainder discard; no last-day plug.

5. **Current booking-day fee vs mid-day auth**  
   Past closed days (`value_date < booking_day`) get fees immediately on back-value re-eval. Current day’s fee only at EOD (after E7, E8, E10). Auth-B therefore sees −205.00, not −230.00.

6. **Day 3 after E7**  
   −395 + 400 = +5.00 → no fee.

7. **Partial settlement remainder**  
   Debit settle amount; clear the entire hold (release unspent hold).

8. **Auth-B at window end**  
   Stays `DECLINED`. Only still-`ACTIVE` auths become `OPEN_AT_WINDOW_END`.

9. **BHD 10.000 / 3**  
   3.334 + 3.333 + 3.333 (integer fils remainder on first parts).

10. **E7/E9 reversal model**  
    New `REVERSAL` entry, opposite sign, same `value_date`, `linkedEntryId` to original.

11. **Double fee same value day**  
    At most one unreversed fee per account/day; re-assess is a no-op if open fee exists.

12. **Production: interest already capitalised then back-valued**  
    Would append an interest-adjustment entry — never edit past capitalisation. Out of scope here because capitalisation is only at Day 6.

13. **BHD overdraft fee**  
    Brief specifies AED 25.00. ACC-002 never overdraws; no BHD fee schedule.

14. **E10 listed after E9 in the brief**  
    Processed by **booking day** (Day 5 with E7/E8) so ACC-002 Day-5 as-known includes the credit. Event ids are labels; economic day is `bookingDay`.

15. **Auth-B path dependence**  
    Real-time decision sticks after restatement. Documented by the intentional failing test; production needs dispute/compensation, not silent re-approval.

16. **Capitalisation in Day 6 closing**  
    Yes — posted after accrual on the pre-cap closing; final printed Day 6 includes the credit.
