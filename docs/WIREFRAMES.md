# Route wireframes

Each line is a row in reading order. Brackets indicate controls. A slash between actions indicates alternatives. In Arabic mirror horizontal groups. Phones stack rows when constrained. See [screen states](UI_DESIGN.md).

```text
START → covered → resolve local lock → unlock if required
      → read preferences → welcome if incomplete → requested safe route or Home

UNLOCK                          WELCOME
 App name                        1/2 [English] [العربية]
 [Verify identity]               Storage, backup and privacy explanation
 [Credential] [Retry]            [Continue] [Skip]
 Enrollment recovery             2/2 [Photo] [Name] [Save] [Skip]

HOME                            PORTFOLIO
 Gold Tracker          [Hide]    Portfolio                 [Hide]
 Remaining cost                  Total grams and cost
 Estimated sale value            24K       grams | average cost
 Unrealized amount | percent     Cost | dealer buy | value
 Credit · time      [Refresh]    Realized | unrealized
 [Buy] [Sell]                    Repeat for 21K then 18K
 Realized | combined             Source · time       [Prices]
 24K / 21K / 18K holdings
 Lifetime spend | proceeds
 [Prices]

TRANSACTIONS                    TRANSACTION DETAIL
 [Karat] [Type] [Clear]          [Back] Kind · karat
 [Buy] [Sell]                    Date · weight · input mode
 Day · kind · karat    [Open]    Entered amount · total
 Grams · amount                  Allocated cost · gain for sale
 Repeat newest first             Note
                                 [Edit] [Delete] → confirmation

NEW / EDIT                      PRICES
 [Back] Buy / Sell               [Back] Gold prices  [Refresh]
 [24K] [21K] [18K]               Credit · status · retrieval time
 Available weight                24K Dealer · observation time
 [Grams]                         Pays you | charges you per gram
 [Per gram / Total] [Amount]     Repeat 21K and 18K
 [Date] [Time] [Note]            Indicative price disclaimer
 Normalized total · gain
 [Save] [Cancel]

ANALYTICS                       SETTINGS
 [7 days] [30 days] [All]        [Profile] [Language] [Theme]
 Value chart                     [Hide balances] [App lock]
 Realized / unrealized chart     [Backup and restore]
 Dated accessible rows           Storage and transfer explanation
 Credit by source

PROFILE                         BACKUP
 [Back] Photo                    [Back] Loss warning
 [Camera] [Gallery] [Remove]     [Export] → passphrase twice → save/share
 [Name]                          [Restore] → file → passphrase → validate
 [Save] [Cancel]                 Counts and replacement warning
                                 [Cancel] [Replace] → guarded reload

TAB BAR   [Home] [Portfolio] [Transactions] [Analytics] [Settings]
```

Tabs persist only on the five roots. Back pops a child. Back from a non-Home root returns to Home before platform exit. Unsaved forms require discard confirmation. New trade success returns to origin and announces save. Edit returns to refreshed detail. Delete returns to filtered history. Skip completes onboarding with current language and any already saved profile. Missing IDs return to history. Canceling picker returns to caller. Successful replacement clears the stack and restarts guards. Unlock cannot be popped to expose content.
