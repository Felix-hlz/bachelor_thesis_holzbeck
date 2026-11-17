# Data source catalogue

Last audited: **2026-09-20** (§4.1 extended and §4.5 added 2026-09-26; §3.8 added 2026-09-26; paths updated after the folder reorganization 2026-09-27; §1.5 updated and checked 2026-10-01; §3.9 added and checked 2026-10-04; §3.10 removal of the derived AMECO file recorded 2026-10-06; use of VGRdL Revision 2005 and of the OECD `DEU` series by `SCM_Main/R/49_vintage_check.R` added 2026-11-04)

This is the central guide to the data available in this repository. Start with the quick index, then use the detailed entry to check variables, years, geography, units, and paths before building an input panel.

## Folder reorganization, 2026-09-27

The user reorganized the project folders, and the paths in this catalogue were updated in place. The old paths are listed here for traceability:

| Old path (before 2026-09-27) | New path |
|---|---|
| `Data/Raw/…` (root) | Sources used by `SCM_Main`: `SCM_Main/Data/Raw/…`, with the StaLa investment workbooks under `VGRdL/StaLa BaWu/Investitionen/` and the three VGRdL workbooks under `VGRdL/Revision 2005/`. All others: `Archive/Exploratory/Data/Raw/…` |
| `Data/Interim/`, `Output/Tables/` | `Archive/Exploratory/Data/Interim/`, `Archive/Exploratory/Output/Tables/` |
| `DDR_Pilots/`, `Comparison_GDR/`, `West10_StaLa_Comparison/`, `SCM_Analysis East Germany/`, `SCM_Analysis_GCFC/` | `Archive/Exploratory/<same folder>/` |
| `Literature/Literature cleaned/` | `Literature/` |

- The legacy root `Data/Raw/` tree is kept complete under `Archive/Exploratory/Data/Raw/`. Where an entry now names a `SCM_Main/Data/Raw/` path, the archive copy is a mirror. Checked 2026-09-27:
  - Byte-identical (MD5): Fachserie 18 Reihe 1.5 and S.27, Historisches Heft 34, the Fachserie 14 manifest, the Bundesbank PDF, OECD SNA93, OECD STAN08BIS, `TabellenteilR1B3_BS2004.xlsx` and the three VGRdL Revision-2005 workbooks.
  - `BAI_NAnl_jew.xls` and `BAI_NAnl_kon.xls` differ in bytes, but all five sheets have identical cell contents.
- **Git status:** `Archive/`, `Literature/`, `External/`, `SCM_Main/Data/Raw/` and `SCM_Main/Data/External/` are local only and excluded from Git (`.gitignore`). Paths into them are valid only in the local working copy. The legacy state is preserved in the Git tag `legacy-analysis-2026-09`.

## How to read this catalogue

- **Primary source** means the preferred local source-of-record. Files under `SCM_Main/Data/Raw/` and `Archive/Exploratory/Data/Raw/` (formerly `Data/Raw/`), and third-party replication packages under `External/` and `SCM_Main/Data/External/`, must be treated as immutable.
- **Mirror** means another local copy of the same or substantially the same source. Prefer the primary path unless an analysis is deliberately self-contained.
- **Prepared/derived** means project-produced data. These are convenient inputs, but their source manifests and construction code must be checked before reuse.
- Year ranges describe the local file, not necessarily the complete universe available from the provider. Coverage can be shorter for individual variables or units.
- “Units” below means the observational geography or entity. Monetary/statistical measurement units are stated separately where they are known.
- Large publication and replication collections are catalogued by coherent dataset family. Thousands of age-format files, regression variants, and generated figures are not repeated one by one; their inventory document or containing path is given instead.

## Quick index: what should I look at?

| Need | Best local starting point | Years | Units |
|---|---|---:|---|
| West German GDP and Abadie predictors | Abadie et al. replication data | 1960–2003 | West Germany + 16 OECD countries |
| West German investment by Land/sector | VGRdL historical and post-1991 workbooks | 1970–2010, file-dependent | German Länder, Germany, East/West aggregates |
| Länder/West10/East5 GDP in the same pre-2005 vintage as the StaLa investment data | StaLa BW `SCM_Main/Data/Raw/VGRdL/StaLa BaWu/BIP/` (added 2026-09-23) | 1970–1990 and 1991–2004 | 11 old Länder incl. Berlin-West; 16 Länder and East/West aggregates |
| German national accounts and investment components | Destatis Fachserie 18 Reihe 1.5 | 1970–2022 | Former Federal territory and Germany |
| German long macro/financial series | Bundesbank long time-series compendium (April 2026 PDF; September 2026 XLSX) | mostly 1950–2025 | Germany/West Germany + selected international units |
| East German/East5 GDP and national accounts | Heske ZA8208 and ZA8375 | 1950–2000, table-dependent | GDR, FRG, East Germany/new Länder aggregates |
| East/West German industrial output, employment, investment | Heske ZA8568; Glitz–Meyersson data | 1950–2000 | GDR/East Germany, FRG/West Germany, industries |
| Historical East German demography | Franzmann ZA8267 | 1939–1998, table-dependent | GDR, FRG, Länder/districts/municipality classes |
| East German GDP/industry cross-checks | Sleifer ZA8466 | 1936–1992 | GDR and FRG |
| International GDP/population over very long horizons | Maddison 2010/2013/2023 | year 1–2022, release-dependent | countries and regions |
| International output, employment and productivity | Total Economy Database | 1950–2015 | about 143 economies |
| International growth accounting/TFP | Total Economy Database | 1990–2014 | about 143 economies |
| Nominal long-term interest rates for the SCM predictor | OECD Economic Outlook 119 IRL + European Commission AMECO ILN (§3.9) | 1970–1988; Greece from 1973 | West Germany + 16 ADH donors |
| Real GDP growth (SCM predictor) and unemployment rate (balance only) | European Commission AMECO OVGD, ZUTN (§3.10; added 2026-10-05) | 1970–1988; unemployment complete from 1972 | West Germany (AMECO `D_W`) + 16 ADH donors. *Later on 2026-10-05: only the unemployment rate is still used; real GDP see next row.* |
| Real GDP: covariate `real_gdp_growth` and series `real_gdp_index` (since 2026-10-05) | Donors: OECD SNA93 Table 1 `B1_GE`/`V` (§3.3). West10: StaLa GDP companion, real GDP derived from the per-resident tables (§1, Baden-Württemberg extracts) | 1970–1988 levels; growth from 1971 | West10 + 16 ADH donors |
| OECD national accounts and sectoral investment | OECD SNA93/STAN extracts | 1970–2019, file-dependent | 33–38 OECD/member economies |
| Socialist-economy macro data | wiiw/COMECON extract | 1944–1993 overall; sparse by series | Albania, Bulgaria, CMEA, CSSR, GDR, Hungary, Poland, Romania, USSR, Yugoslavia |
| Global investment share | PWT-style export | 1950–2023 | 185 countries |
| Systemic banking crises with output losses (shock-country rule) | Laeven–Valencia (IMF) 2026 database, `SCM_Main/Data/Raw/IMF/` (added 2026-09-25) | crisis starts 1970–2023 | countries worldwide (one row per crisis) |
| Bilateral merchandise trade with West Germany (spillover trade rule) | CEPII TRADHIST v4, `SCM_Main/Data/Raw/CEPII/TRADHIST_v4.dta` (added 2026-09-26) | 1827–2014 | exporter × importer dyads; `WDEU`/`EDEU` to 1990, `DEU` from 1991 |
| War, conflict, trade and macro panels | Price of War replication package | 1086–2030 across component sources | global country/dyad/event panels |
| Industrial espionage, patents and productivity | Glitz–Meyersson replication package | mainly 1950–1989 | East/West Germany, industries/products/patents |
| Penalized synthetic control code (+ Lalonde NSW/PSID matrices) | Abadie–L'Hour `pensynth` repository clone (added 2026-09-25) | 1974–1978 (Lalonde earnings) | US individuals (NSW treated, PSID controls) |

## 1. German national accounts, Länder, investment and public finance

### 1.1 Destatis Fachserie 18 Reihe 1.5 — long national-accounts series

- **Variables:** GDP, gross national income and national/disposable income; per-capita measures; saving and net lending; household income and use; compensation, wages, employment, hours, productivity and unit labour costs; gross value added by industry; GDP expenditure components; private/government consumption; household consumption by purpose; gross fixed capital formation (GFCF), construction, equipment and other assets; exports and imports; current-price, chained-volume, index, growth-rate and deflator presentations depending on sheet.
- **Years:** generally 1970–2022. The territorial break is explicit: former Federal territory before reunification and Germany from 1991.
- **Units/geography:** national aggregate; former Federal territory and unified Germany. Example investment sheets report EUR billions; other sheets use EUR, indices, percentages, per-capita and per-worker measures.
- **Path:** `SCM_Main/Data/Raw/Destatis/Fachserie 18 Reihe 1.5.xlsx`.
- **Navigation:** the workbook sheet `Inhalt` is the authoritative internal contents list.

### 1.2 VGRdL national accounts of the Länder

#### `vgrdl_r1b1_bs2010_0.xlsx`

- **Variables:** GDP and GVA at current prices and as chained-volume measures, detailed sectors, employment, employees, hours, population, GDP/GVA per employed person, hour and resident, shares, indices and growth rates.
- **Years:** 1991–2010.
- **Units/geography:** all 16 Länder, Germany, former/new Länder aggregates with and without Berlin. Monetary levels are mainly million EUR; productivity/per-capita values, indices, percentages and growth rates are also present.
- **Primary path:** `SCM_Main/Data/Raw/VGRdL/Revision 2005/vgrdl_r1b1_bs2010_0.xlsx`.
- **Mirror:** `Archive/Investment Data/vgrdl_r1b1_bs2010_0.xlsx` and self-contained analysis copies.

#### `vgrdl_r1b3_bs2010_0.xlsx`

- **Variables:** GFCF, new fixed assets, equipment/other assets and construction; current-price and chained-volume series; total economy and detailed sectors.
- **Years:** 1991–2008.
- **Units/geography:** all 16 Länder, Germany, former/new Länder aggregates with/without Berlin. Values include million EUR, chained indices, growth rates and shares.
- **Primary path:** `SCM_Main/Data/Raw/VGRdL/Revision 2005/vgrdl_r1b3_bs2010_0.xlsx`.
- **Mirror:** `Archive/Investment Data/vgrdl_r1b3_bs2010_0.xlsx` and self-contained analysis copies.

#### `vgrdl_r3b1_bs2006.xlsx`

- **Variables:** GDP/GVA at current and constant prices; GDP/GVA per worker and resident; employee compensation and wages; household income, transfers, taxes and contributions; new fixed assets; capital stock, gross/net fixed assets; employment, employees and population; sector breakdowns.
- **Years:** 1970–1991.
- **Units/geography:** the 11 West-German Länder including Berlin-West and the former Federal territory aggregate. Price bases include current prices, 2000 prices and replacement values, depending on table.
- **Primary path:** `SCM_Main/Data/Raw/VGRdL/Revision 2005/vgrdl_r3b1_bs2006.xlsx`.
- *Verified 2026-10-06 (sheet titles read):* investment appears only as "15. Bruttoanlageinvestitionen – Neue Anlagen in jeweiligen Preisen" and "16. … (preisbereinigt, verkettet)" (15.1/16.1 total, .2–.4 branches). Tables 18–21 are capital stock. There is **no full GFCF table for 1970–1991**; full GFCF exists only in `vgrdl_r1b3_bs2010_0.xlsx` (1991–2008). Hence no Revision-2005 GFCF series covers 1970–2002.
- **Mirror:** `Archive/Investment Data/vgrdl_r3b1_bs2006.xlsx` and self-contained analysis copies.
- **Use in `SCM_Main` (added 2026-09-26; covers this file and `vgrdl_r1b3_bs2010_0.xlsx`; copies in `SCM_Main/Data/Raw/VGRdL/Revision 2005/`):** seam diagnosis only (`SCM_Main/R/14_seam_diagnosis.R`).
  - Sheets used: r3b1 `15.1` (new assets, current prices, million EUR, 1970–1991, rows 6–27) and `16.1` (price-adjusted chained Land growth rates, percent, 1971–1991); r1b3 `2.1` and `6.1` (same concepts, 1991–2008, column „alte Bundesländer ohne Berlin“ = West10).
  - r3b1 15.1: the 11 Länder add up to the former territory (≤ 0.002 million EUR). The West10 1991 level agrees across the two workbooks within 0.005 million EUR.
  - The chained volumes are not additive. A West10 chain before 1991 is not published and is self-chained with previous-year nominal weights; this reproduces the published former-territory (r3b1 16.1) and West10 (r1b3 6.1) growth within 6e-8 pp.
  - *Addition later on 2026-09-26:* the branch tables r3b1 15.2–15.4/16.2–16.4 and r1b3 2.2–2.4/6.2–6.4 (agriculture, forestry and fishing; producing industry; services) are used as well. They share the total's layout; continuation sheets carry the title in column B.
  - Checks: the self-chaining reproduces the published branch aggregates within 2.2e-5 pp. The nominal branches add up to the total within 0.05 million EUR.
  - *Change 2026-09-27 (user decision):* the seam diagnosis is nominal only. It now reads r3b1 15.1–15.4 and r1b3 2.1–2.4. The price-adjusted tables (r3b1 16.k, r1b3 6.k) and the self-chaining are no longer used; the self-chaining result above stays as a verified record.
  - *Addition 2026-11-04 (user request; `SCM_Main/R/49_vintage_check.R`, verified):* the price-adjusted tables are read again, for the vintage check of the treated series. Sheets: r3b1 15.1–15.4 (nominal weights) and 16.1–16.4 (block „Index (1991 = 100)“, rows 28–49, 1970–1991); r1b3 2.1–2.4 and 6.1–6.4 (block „Index (2000 = 100)“, rows 24–41, 1991–2008); r1b3 table `1.` („Bruttoanlageinvestitionen in jeweiligen Preisen“, million EUR, 1991–2008) for a GFCF / new-assets ratio check only.
    - West10 is chained over the ten Länder with previous-year nominal weights to 1991 and follows the published West10 index from 1992. The chaining reproduces the published former-territory index (≤ 2.3e-5 pp) and the published West10 index (≤ 5e-11 pp).
    - The Germany columns of 2.k and 6.k equal OECD STAN08BIS `DEU` exactly (§3.3, addition of 2026-11-04).
    - Revision 2005 still has no West10 GFCF before 1991; `49_` moves StaLa GFCF to the Revision-2005 path of new fixed assets. The nominal GFCF / new-assets ratio of the two vintages agrees within 0.14 log points in 1992–2002 (0.45 in 1991).
  - *Addition later on 2026-11-04 (user request: a full additional run on Revision 2005; `SCM_Main/R/10_data_treated.R` `build_rev2005_series()`, `build_rev2005_real_gdp()`, selected by `SCM_TREATED_VINTAGE=rev2005`):* the three workbooks supply every West10 series of that run, 1970–2008 (the analysis uses 1970/1976–2006):
    - real new fixed assets (r3b1 16.k with 15.k weights; r1b3 6.k with 2.k), real GFCF from 1991 (r1b3 table `5.` „Bruttoanlageinvestitionen (preisbereinigt, verkettet)“, block „Index (2000 = 100)“, rows 24–41, with table `1.` weights), nominal new fixed assets (r3b1 15.k; r1b3 2.k), nominal GFCF from 1991 (r1b3 table `1.`), nominal GDP (r3b1 1.1, rows 6–27; `vgrdl_r1b1_bs2010_0.xlsx` table 1.1, rows 6–25, 1991–2010), real GDP 1970–1991 (r3b1 5.1, block „Index (1991 = 100)“, rows 28–49, with 1.1 weights).
    - Calculation status (read from the workbooks): r3b1 „Berechnungsstand des Statistischen Bundesamtes: August 2006“ (cover: „Rückrechnung 1970 bis 1991 – Arbeitstabellen – Ergebnisse der Revision 2005“, December 2007); r1b3 and r1b1 August 2010.
    - Before 1991 there is no West10 GFCF: the run uses new fixed assets times StaLa's GFCF / new-assets ratio (nominal: rescaled to Revision 2005's own 1991 ratio). Checks (all pass): every chaining reproduces the published former-territory and West10 indices (≤ 2.3e-5 pp); Land sums and the common year 1991 agree within 0.05 million EUR (largest 0.009, GDP).
      - *Change 2026-11-05 (user decision: "Yes, switch it", scope "everything pure"; `10_` `build_rev2005_series()`):* the run no longer uses GFCF for West10. Arm 1's treated series is total new fixed assets (real: r3b1 16.1 with 15.1 weights, r1b3 6.1; nominal: r3b1 15.1, r1b3 2.1), the same series as arm 2's total, so the run takes no StaLa input. The construction in the bullet above (published GFCF from 1991, StaLa ratio before) is superseded for the run; r1b3 tables `1.` and `5.` are no longer read by it (`49_` still reads table `1.` for its ratio check). West10's `gfcf_share` covariate is nominal new fixed assets / nominal GDP in this run (donors: GFCF / GDP, unchanged). Comparability: West10 new fixed assets against donor GFCF. GFCF is new fixed assets plus the balance of purchases and sales of used fixed assets (SCM_Main/README.md §2.0, "Direction of the Neue Anlagen–GFCF drift"); arm 2 makes the same comparison against STAN donor GFCF.
    - Level differences to StaLa at current prices [verified, 1970–2002]: GFCF −0.36% to +2.55% (−0.28% in 1970, 0.00% in 1991, +2.55% in 2002); GDP +1.21% to +3.39% (Revision 2005 higher throughout). Real GDP growth 1971–1988: +0.11 pp a year on average (largest annual difference 0.44 pp).
  - *Role change 2026-11-07 (user decision; `SCM_Main/README.md` §4, "Revision 2005 as the main run"):* the run on these workbooks is the thesis's **main run**; the StaLa delivery (§1.2, BaWü extracts) becomes the vintage robustness check. Files, sheets, concepts, paths and processing are unchanged; only the role in the thesis changes. The code default stays StaLa (`SCM_TREATED_VINTAGE` unset).
  - **Classification (verified 2026-09-27):** both workbooks follow the Revision-2005 Länder accounts, published by WZ 2003 / NACE Rev. 1.1 (AK VGRdL, *Methodenbeschreibung ESVG 1995/Revision 2005*, as of July 2011, https://www.statistikportal.de/sites/default/files/2018-09/Methoden_ESVG1995RV2005.pdf, pp. 29 and 72–73; Destatis revisions page: WZ 2003 until Revision 2011).
    - The workbooks themselves do not state their classification; their notes mention WZ 93 only for the mid-1990s switch of the underlying statistics.
    - The StaLa BS2004 delivery (§1.2, BaWü extracts) is WZ 93.
    - Investment is assigned to branches by establishment focus (*Betriebsschwerpunkt-Konzept*, methods description p. 57).

#### Baden-Württemberg statistical-office investment extracts

- **Variables:** gross fixed investment and new fixed assets for the total economy, agriculture/forestry/fishing, producing industry and services.
- **Years:** 1970–1990 in both legacy workbooks.
- **Units/geography:** West-German Länder and former Federal territory; million DM. One workbook uses current prices and the other 1995 prices.
- **Paths:** `SCM_Main/Data/Raw/VGRdL/StaLa BaWu/Investitionen/BAI_NAnl_jew.xls` and `SCM_Main/Data/Raw/VGRdL/StaLa BaWu/Investitionen/BAI_NAnl_kon.xls`.
- **Post-1991 companion:** `SCM_Main/Data/Raw/VGRdL/StaLa BaWu/Investitionen/TabellenteilR1B3_BS2004.xlsx` covers 1991–2002, all 16 Länder, Germany and East/West macroregions, with GFCF/new assets/equipment/construction in current and 1995 prices and sector splits. `TextteilR1B3_BS2004.xlsx` supplies definitions and methodological text.
- **Correction, 2026-09-21 (verified from the sheet headers):** the unit of the two legacy workbooks is **million EUR** (cell A5 `Mill. EUR`), not million DM as stated above. Full GFCF (`BAI`; post-1991 tables 1 and 2) is reported only for the total economy; the branch split (`NeuAnl_*`; post-1991 tables 3–8) exists only for new fixed assets. The 1970–1990 block is a backcast at calculation status 2001 and the 1991–2002 block has calculation status August 2004, both ESVG 1995 before Revision 2005 and WZ 93 (StaLa reply recorded in `project_context.md`, 2026-09-17).
- **GDP companion (added 2026-09-23; delivered by StaLa BW, Felix Dressel, in reply to the request of 2026-09-18):** folder `SCM_Main/Data/Raw/VGRdL/StaLa BaWu/BIP/`, raw e-mail attachments. The reply is undated in the pasted text; the file timestamps are 2026-09-23. Checked read-only on 2026-09-23.
  - `BIP_BWS_jew.xls`: 1970–1990, the 11 old Länder including Berlin-West plus the former Federal territory; million EUR, **current prices**. GDP (table 1.1) and GVA in total and for agriculture, producing industry and services (table 1.2). Backcast, calculation status 2001, ESVG 1995. The sum of the 11 Länder equals the former-territory column in every year.
  - `BIP_jew_pro_Kopf.xls` / `BIP_kon_pro_Kopf.xls`: same years and units of observation; EUR, **current prices** (tables 8.1–8.3) and **1995 prices** (tables 9.1–9.3). GDP per resident, GDP per employed person, and GVA per employed person in total and by the three branches.
  - **Caution:** the 1970–1990 files contain **no** real GDP level and **no** population, although the covering e-mail mentions GDP in 1995 prices. Population can be derived only as current-price GDP ÷ current-price GDP per resident. A real GDP level then follows as 1995-price GDP per resident × that population. Both are derived values and must be labelled as such.
  - `TabellenteilR1B1_BS_2004.xlsx`: joint publication „Bruttoinlandsprodukt, Bruttowertschöpfung“ (Reihe 1 Band 1), calculation status August 2004/February 2005, ESVG 1995 before Revision 2005. It covers 1991–2004 for all 16 Länder and Germany (sheets without suffix) and for the East–West aggregates old/new Länder with or without Berlin (sheets `… (2)`). Content: GDP, GVA by branch, GDP and GVA per employed person and per hour, GDP per resident, employed persons, hours worked, and residents (table 13, thousand persons). Values are in current prices and **1995 prices** (fixed base, therefore additive: old Länder without Berlin plus new Länder including Berlin equals Germany exactly). Berlin appears only as a whole, so there is **no** aggregate „new Länder including Berlin-East“.
  - **Verified links (2026-09-23):** for 1991–1999, `3.1 (2)` „neue Bundesländer ohne Berlin“ equals Heske ZA8208 table 4.0.0 column 1 to within ±0.5 million EUR. In 2000 the value is 160 million EUR (0.07%) lower. The residents in `13. (2)` equal the East5 population in `Archive/Exploratory/SCM_Analysis East Germany/prepared/level_panel.csv` for 1991–2000. West10 = „alte Bundesländer ohne Berlin“ from 1991, and the sum of the ten Länder columns without Berlin-West for 1970–1990. It is the same calculation-status pair as the StaLa investment files above.
  - **Use and mirror (2026-09-23):** `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/VGRdL/StaLa BaWu/TabellenteilR1B1_BS_2004.xlsx` is a byte-identical copy (same SHA-256). There, sheets `3.1 (2)` and `13. (2)` supply East5 GDP growth and residents for 1991–2004 in place of Heske 4.0.0 and VGRdL BS2010.
  - **Use in `SCM_Main`, real GDP (added 2026-10-05; user decision):** `SCM_Main/R/10_data_treated.R` `build_stala_real_gdp()` derives West10 real GDP for 1970–1990 in million EUR at 1995 prices.
    - **Derivation:** per Land, nominal GDP (`BIP_BWS_jew.xls`, sheet `BIP`) × GDP per resident at 1995 prices (`BIP_kon_pro_Kopf.xls`, sheet `BIP_je Einw`) ÷ GDP per resident at current prices (`BIP_jew_pro_Kopf.xls`, sheet `BIP_je_Einw`), summed over the ten Länder without Berlin-West. This equals 1995-price GDP per resident × the implied population; the result is a **derived** value, as the caution above requires.
    - **Checks (verified):** the same derivation through GDP per employed person (sheets `BIP_je ET` / `BIP_je ET `) agrees to 1.5e-7 (relative); the 11-Land sum agrees with the former territory's own figures to 6e-8; the nominal Land sum equals the territory column within 0.002 million EUR.
    - **Territory effect:** Berlin-West is about 3.7% of real GDP; excluding it changes growth by at most 0.11 pp (mean 0.04 pp) in 1971–1988.
    - **Use:** the treated unit's `real_gdp_growth` (from 1971) and `real_gdp_index` in the panels (`12_` `read_real_gdp()`).
  - **Use in `SCM_Main` (added 2026-09-26):** `SCM_Main/R/10_data_treated.R` (`build_stala_series("nominal")`) reads West10 nominal GDP from `BIP_BWS_jew.xls` sheet `BIP` (1970–1990) and `TabellenteilR1B1_BS_2004.xlsx` sheet `1.1` (1991–2002, checked against `1.1 (2)` „alte Bundesländer ohne Berlin“ within 2e-10). Together with nominal investment from `BAI_NAnl_jew.xls` (sheets `BAI`, `NeuAnl_*`) and R1B3 tables `1.` and `3.1`–`3.4` it forms the denominator and numerators of the `rate` variant. All Länder sums reconcile with the published totals (max. residual 0.015 million EUR).
  - **Limitations:** the calculation-status break at 1990/1991 has no overlap year. The data are old calculation statuses and must be cited as „Arbeitskreis Volkswirtschaftliche Gesamtrechnungen der Länder, Berechnungsstand …“. According to StaLa, an arithmetic link to *Historisches Heft 34* (calculation status 1998, before ESVG 1995) is not recommended. StaLa has no documented Berlin-East results after 1998.
- **Analysis copies:** `Archive/Exploratory/SCM_Analysis_GCFC/Data/Raw/VGRdL/StaLa BaWu/` holds all four files. The two XLSX files are byte-identical to the root copies. The two XLS copies differ in bytes from the root copies but have identical size, timestamp, sheet names and cell contents in every sheet (checked 2026-09-21). *(2026-09-27: "root copies" means the former `Data/Raw/` files, now under `Archive/Exploratory/Data/Raw/`.)*

### 1.3 Destatis Fachserie 14 Reihe 3.1 — Rechnungsergebnisse des öffentlichen Gesamthaushalts

- **Variables:** annual public-budget results: receipts, expenditure, financing and functional/economic classifications for the public sector. Exact classification changes across editions and must be checked in the relevant year.
- **Years/files:** annual editions 1974–2010: PDFs for 1974–2000 and XLS workbooks for 2001–2010.
- **Units/geography:** Germany/federal public sector, federal government, Länder, municipalities and other public-budget groupings as defined in each edition; nominal DM/EUR and classification-specific units.
- **Primary path:** `SCM_Main/Data/Raw/Destatis/Fachserie 14 3 1/`.
- **Inventory:** `SCM_Main/Data/Raw/Destatis/Fachserie 14 3 1/download_manifest.json`.
- **Mirrors/older experiments:** `Archive/Investment Data/Destatis Fachserie 14 3 1/` and individual files under `Archive/Investment Data/`.

### 1.4 Other Destatis historical publications

- `SCM_Main/Data/Raw/Destatis/Fachserie 18 Reihe S.27.pdf`: historical German national accounts; consult the publication tables for exact variables, territory and years.
- `SCM_Main/Data/Raw/Destatis/Historische Hefte/`: Historical Hefte 23, 25, 27, 29, 30, 32, 33 and 34. These are table-rich statistical publications rather than tidy datasets. Heft 33 (2000), *Entstehung und Verwendung des Bruttoinlandsprodukts 1970 bis 1989*, table 2.1 (pp. 136–137) holds GDR-wide GDP and `Anlageinvestitionen` in current Mill. Mark for 1970, 1972, 1975 and 1978–1989; tables 2.3–2.4 split GFCF by sector/58 branches and equipment/construction.
- `Archive/Exploratory/Data/Raw/DDR/Destatis Heft_33.pdf`: statistical reconstruction for the former GDR/new Länder.
- `Archive/Exploratory/SCM_Analysis East Germany/sources/destatis_heft33_table2_1_gdr_current_prices.csv`: hand transcription of Heft 33 table 2.1 (pp. 136–137). It holds GDR-wide `Anlageinvestitionen` and GDP in Mill. Mark at current prices, plus the printed GFCF/GDP share, for 1970, 1972, 1975 and 1978–1989. `R/03_prepare_investment_rate_panel.R` checks the levels against the printed shares. The same script combines them with Heske ZA8208 1.4.0, the GDR-wide pair in 1995 euros, to build East5's current-price investment rate.
- `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Hefte/heft34_ddr_territory_1991_1998.csv`: project-extracted Heft 34 table for 1991–1998 with GDP at 1991 prices, GDP per resident and population for the new Länder including Berlin-East, plus separate Berlin-West/Berlin-East GDP and population. Units are million DM, DM per resident and thousand persons.
  - **Provenance (added 2026-09-23):** the table is extracted from tables 16.1–16.8 (PDF pp. 365–379, odd) of `SCM_Main/Data/Raw/Destatis/Historische Hefte/Historisches Heft 34.pdf` by `Archive/Exploratory/SCM_Analysis East Germany/R/Helpers/extract_heft34.py` (pypdf). Its paths were fixed on 2026-09-23.
  - The script writes a regenerated copy to `Archive/Exploratory/SCM_Analysis East Germany/sources/heft34_ddr_territory_1991_1998.csv` and evidence to `audit/heft34_*.json`. That copy is byte-identical (SHA-256 `046c31c9…`) to this frozen file and to `Archive/Exploratory/DDR_Pilots/Sleifer_Heske_East5_MPD2010_SCM_1960/sources/`.
  - `01_prepare_data.R` reads the frozen file and stops if the regenerated copy differs.

### 1.5 Deutsche Bundesbank long time series

- **Variables:** international GDP/GDP per capita/unemployment/prices/current accounts; money and banking; interest and capital markets; German output, GVA, investment, saving, financial balances, housing, R&D and patents; labour, wages and productivity; prices; firms; public finance; external accounts; exchange rates and purchasing power.
- **Years:** table-dependent, mostly 1950–2025. The local PDF is dated 2026-04-01.
- **Units/geography:** Germany, with West-Germany/Germany breaks around 1991, plus selected countries and country groups. Units vary by table.
- **Primary path:** `SCM_Main/Data/Raw/Bundesbank/Bundesbank 0-lange-zeitreihen-data.pdf`.
- **Newer workbook (added 2026-10-01):** `SCM_Main/Data/Raw/Bundesbank/Bundesbank Lange Reihen.xlsx` (raw input; do not edit). Its cover/contents are dated **3 September 2026**; the [Bundesbank download page](https://www.bundesbank.de/de/statistiken/lange-zeitreihen-1007174) lists the XLSX on 14 September 2026. The user added the local file on 1 October 2026; its original download date is not documented. The PDF above is dated 1 April 2026, with the relevant tables dated 5 March 2026. The workbook is a **later release of the same compendium**, not a byte-identical or fully value-identical copy.
  - **Relevant sheets and measurements:** `IV.6` reports *real annual percentage changes* in total gross fixed capital formation (GFCF/Bruttoanlageinvestitionen), government GFCF, private residential GFCF, and corporate plus non-residential household GFCF, with percentage-point contributions for the latter components; it reports no investment levels. Total growth is present for 1960–2025 (the 1960 growth rate refers to a previous-year comparison); the components start in 1961. `I.1` and `I.2` report real GDP and real GDP-per-resident indices (2020=100) and annual percentage changes, with German observations from 1950 onward. Other sheets cover the macroeconomic/financial topics in the variable summary above; their individual coverage and units vary.
  - **Geography and breaks:** the `IV.6` footnote says West Germany through 1990 and unified Germany from 1991; 1960–1969 follow ESVG 1979, 1970–1990 ESVG 1995, and 1991 onward ESVG 2010. The `I.1` footnote gives the same accounting eras and geography, and notes estimated Saarland/Berlin-West values through 1959. The workbook's `Hinweise` explicitly warn that linked series differ in methodology and territorial coverage. These national West German rates are **not** the fixed West10 (ten old Länder excluding Berlin) outcome used by `SCM_Main`; no fixed-West10 component levels or industry split is supplied here. Licensing terms for reuse beyond the Bundesbank's public download were not checked.
  - **PDF comparison (read-only, 2026-10-01):** sheet `IV.6` and PDF p. 25 have the same table and footnote. All **62** total-GFCF growth observations for 1960–2021 agree when XLSX precision is rounded to the PDF's one decimal. The four 2022–2025 observations differ (e.g. 2022 PDF −0.1%, XLSX +0.3%; 2024 PDF −3.3%, XLSX −2.1%), consistent with a revised later release. Do not describe the entire files as identical.
  - **1960-start assessment:** an exploratory West German *growth index* can be chained from sheet `IV.6` and anchored to a chosen 1970 level, but the 1969/1970 ESVG change, the West-Germany-versus-West10 territory difference, and the absence of published pre-1970 levels prevent treating it as a seamless extension of the project outcome. On 1971–1988 overlap, its total growth differs from the prepared StaLa West10 GFCF series by up to 0.98 percentage points (annual comparison); this is diagnostic, not a validated bridge. The current OECD SNA93 donor GFCF inputs also start in 1970.
- **Mirrors:** `Archive/Investment Data/Bundesbank 0-lange-zeitreihen-data.pdf` and trial extracts/results under `Archive/Investment Data/results_bundesbank_data_trial/`.
- **Related small file:** `Archive/Diskontsätze Bundesbank.csv` contains historical Bundesbank discount-rate observations.

## 2. East Germany/GDR historical datasets

The GESIS table archives contain one `.xls` file per published table plus `Tabellenverzeichnis.doc`. The accompanying PDFs provide definitions and sources. These are the preferred documents to consult before extracting a series.

### 2.1 Heske ZA8208 — GDP, consumption and employment

- **Contents:** 87 tables. GDP, GVA, employment and productivity; domestic use, consumption, investment, imports and exports; industry detail; levels, shares, indices, growth rates, deflators and conversion factors; East/West comparisons and transition-era new-Länder tables.
- **Years:** mainly 1970–1989 for GDR/FRG comparisons and 1970–2000 for East-German/new-Länder continuation tables.
- **Units/geography:** GDR, FRG/former Federal territory, East Germany/new Länder (table-dependent, with Berlin treatment stated in the table). Units include million DM/euros at current or constant prices, persons/thousands, percentages, indices and per-capita/per-worker measures.
- **Tables:** `Archive/Exploratory/Data/Raw/DDR/ZA8208.xls/`.
- **Inventory:** `Archive/Exploratory/Data/Raw/DDR/ZA8208.xls/ZA8208_Tabellenverzeichnis.doc`.
- **Documentation:** `Archive/Exploratory/Data/Raw/DDR/ZA8208_sb.pdf`, `Archive/Exploratory/Data/Raw/DDR/ssoar-hsrsupp-2005-no_17-heske-bruttoinlandsprodukt.pdf`, and `Archive/Exploratory/Data/Raw/DDR/Heske, 2008, Appendix to Bruttoinlandsprodukt, Verbrauch und Erwerbstätigkeit.pdf`.

### 2.2 Heske ZA8375 — GDR national accounts 1950–1989

- **Contents:** 111 tables. GDP and GDP per resident/employed person; population and employment; GVA by sector; domestic use, private/public consumption, investment, imports/exports; sector shares and productivity; SNA/MPS bridges, price/deflator material and GDR–FRG comparisons. Some tables extend the comparison into the new-Länder transition.
- **Years:** principally 1950–1989; selected comparison/continuation tables reach 2000.
- **Units/geography:** GDR and FRG, with East-German/new-Länder comparison tables. Units include current and constant-price monetary levels, 1995-euro reconstructions, persons/thousands, ratios, indices and percentage changes.
- **Tables/inventory:** `Archive/Exploratory/Data/Raw/DDR/ZA8375.xls/` and `Archive/Exploratory/Data/Raw/DDR/ZA8375.xls/ZA8375_Tabellenverzeichnis.doc`.
- **Documentation:** `Archive/Exploratory/Data/Raw/DDR/Heske, 2009, Volkswirtschaftliche Gesamtrechnung DDR 1950-1989. Daten, Methoden, Vergleiche.pdf`.

### 2.3 Heske ZA8568 — industry in East and West Germany

- **Contents:** 50 tables arranged in blocks: A01–A14 GDR industry; B01–B13 FRG industry; C01–C08 GDR/FRG ratios; D01–D06 East-German transition/index series; E01–E08 comparison/summary tables. Variables are industrial GVA, employment, labour productivity and gross fixed capital formation by branch, with levels, indices, shares and growth rates.
- **Years:** chiefly 1950–1989; transition/comparison tables extend to 2000.
- **Units/geography:** GDR/East Germany and FRG/West Germany, total industry and industrial branches. Units include million 1995 euros, thousand workers, productivity ratios, indices and percentages.
- **Tables/inventory:** `Archive/Exploratory/Data/Raw/DDR/ZA8568.xls/` and `Archive/Exploratory/Data/Raw/DDR/ZA8568.xls/ZA8568_Tabellenverzeichnis.doc`.
- **Documentation:** `Archive/Exploratory/Data/Raw/DDR/Heske, 2013, Wertschöpfung, Erwerbstätigkeit und Investitionen in der Industrie Ostdeutschlands, 1950-2000. Daten, Methoden, Vergleiche.pdf`.

### 2.4 Franzmann ZA8267 — population and demography

> Note: the primary folder is named `Sleifer`, but ZA8267 is the Franzmann demographic archive. The self-contained East-Germany analysis correctly mirrors it under `Franzmann`.

- **Contents:** 45 tables:
  - **A01–A13 population:** stock/change (1939–1989); age/sex (1946–1989); size, growth, density and sex ratio (1950–1992); Länder totals by sex (1950–1998); area/density benchmarks (1950, 1964, 1971, 1981); age/sex/marital status (1950–1981); DDR districts (1950–1989); new Länder + East Berlin (1950–1990); municipality-size classes (1950–1989).
  - **B01–B18 vital events:** natural change (1946–1995); marriages, divorces, family status and remarriage; age-specific fertility (from 1952); reproduction and life expectancy; births/stillbirths/legitimacy; age- and cause-specific mortality; infant mortality; suicide and homicide in the GDR/FRG; East/West fertility comparisons. Individual ranges lie between 1946 and 1995.
  - **C01–C05 households:** household size, persons in private/institutional households, children and age of household head, 1950–1981.
  - **D01–D05 migration:** cross-border migration, age, internal migration and municipality/district movement, 1951–1989 (table-dependent).
- **Units/geography:** GDR and FRG, Länder, DDR districts, new Länder + East Berlin, municipality-size classes; counts, thousands, rates, percentages, density and life expectancy depending on table.
- **Primary tables/inventory:** `Archive/Exploratory/Data/Raw/Sleifer/ZA8267.xls/` and `Archive/Exploratory/Data/Raw/Sleifer/ZA8267.xls/ZA8267_Tabellenverzeichnis.doc`.
- **Mirror:** `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Franzmann/ZA8267.xls/`.

### 2.5 Sleifer ZA8466 — industrial production and GDP

- **A01:** industrial production, West and East Germany, 1936–1954.
- **A02:** industrial employment and capital stock, 1936–1954.
- **A03:** GDR/German industrial-production index (1950=100), 1936–1992.
- **A04:** GDR industrial employment in thousands, 1950–1989.
- **A05:** annual hours per worker, GDR and FRG, 1950–1989.
- **B01:** GDR GDP by industry, index 1950=100, 1950–1991.
- **B02:** GDR employed persons in thousands, 1950–1992.
- **Primary tables/inventory:** `Archive/Exploratory/Data/Raw/Sleifer/ZA8466.xls/` and `Archive/Exploratory/Data/Raw/Sleifer/ZA8466.xls/ZA8466_Tabellenverzeichnis.doc`.
- **Documentation:** `External/ZA8466_sb.pdf` and `External/ZA8466_Quellen_Anmerkungen.pdf`.
- **Mirror:** `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Sleifer/ZA8466.xls/`.
- **Book:** `Literature/Sleifer, 2006, Planning Ahead and Falling Behind.pdf` (full text). Annex B.1 reproduces the B.01 indices, so there is no GDP level table. The East/West relative GDP per capita (about 56% over 1950–1989) appears only as Graph 3.1 (ch. 3.2, p. 53). It is built by extrapolating the official 1991 ratio (31%) backwards with the East and West growth paths. `Archive/Exploratory/SCM_Analysis East Germany/R/04_prepare_gdp_level_predictor.R` reproduces this method from VGRdL 1991 data and TED West Germany.

## 3. International macroeconomic and sectoral data

### 3.1 Maddison historical statistics

- **Maddison 2010:** population (year 1–2030, including projections), GDP (year 1–2008) and GDP per capita (year 1–2008), for countries and regional aggregates. Path: `Archive/Exploratory/Data/Raw/Maddison Project/md2010_vertical.xlsx`.
- **Maddison Project 2013:** GDP per capita in 1990 international Geary–Khamis dollars for countries/regions, year 1–2010. Path: `Archive/Exploratory/Data/Raw/Maddison Project/mpd_2013-01.xlsx`.
- **Maddison Project 2023:** `countrycode`, `country`, `region`, `year`, `gdppc`, `pop`; 131,144 country/region-year rows, years 1–2022. Path: `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Maddison Project/mpd2023.xlsx`.
- **Caution:** releases differ in methodology, units and coverage; do not splice them without documenting a bridge.

### 3.2 Total Economy Database (TED)

#### Output, labour and labour productivity

- **Variables:** GDP in million 1990 GK PPP dollars, million 2014 EKS PPP dollars and million 2014 exchange-rate dollars; population and employment (thousands); annual hours per worker and total hours (millions); GDP per capita and labour productivity per worker/hour under GK/EKS; growth rates of GDP, employment, hours, population, productivity and GDP per capita.
- **Years:** 1950–2015, with shorter coverage for some variables/economies.
- **Units/geography:** about 143 economies, including historical East and West Germany.
- **Primary path:** `Archive/Exploratory/Data/Raw/Total Economy Database/TED_OutputLaborLabor-Productivity1950-2015.xlsx`.

#### Growth accounting and TFP

- **Variables:** GDP growth; labour quantity and quality growth; ICT and non-ICT capital-services growth; factor contributions; TFP growth; labour share.
- **Years:** 1990–2014.
- **Units/geography:** about 143 economies; missingness varies.
- **Path:** `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Total Economy Database/TED_GrowthAccountingTotalFactorProductivity1990-2014.xlsx`.

### 3.3 OECD national accounts and STAN

- **OECD SNA93:** 25,821 observations, 35 countries, 1970–2010. Sixteen transactions include GDP expenditure components, gross capital formation/GFCF and asset categories such as machinery/equipment/weapons, transport equipment, dwellings, other buildings/construction, intellectual property products and cultivated resources. Current and national-base constant prices; national currencies. Path: `SCM_Main/Data/Raw/OECD/OECD SNA93.csv`. Mirror: `Archive/Investment Data/OECD SNA93.csv`.
  - *Addition 2026-10-05 (user decision):* `B1_GE`/`V` (GDP at constant prices, national base year, national currency millions) is now the donors' real GDP for the covariate `real_gdp_growth` and the series `real_gdp_index`, read by `SCM_Main/R/11_data_donors.R` `read_sna93_donors("B1_GE", "V")` via `12_data_covariates.R` `read_real_gdp()`.
    - **Verified:** complete 1970–1988 for all 16 ADH donors. For every donor the base year equals that of `P51`/`V`, the arm-1 donor outcome, so GDP and GFCF come from the same table and vintage. No 1969 observation, so growth starts in 1971.
    - **Comparison with AMECO `OVGD` growth, 1971–1988:** identical for AUT, BEL, CHE and GRC; country means of the absolute difference up to 1.83 pp (PRT), 0.65 (GBR) and 0.52 (NZL; AMECO 1986 −3.6% against SNA93 +2.7%). SNA93 `DEU` growth equals AMECO `D_W` in every year.
    - **Caveat:** the pre-1995 values of each country rest on its own national backcasts, as in every cross-country source of this period.
  - *Addition 2026-11-04 (`SCM_Main/R/49_vintage_check.R`, verified):* `DEU` `P51`/`V` (million EUR, national base year 2005; 1970–1990 have status `E`, OECD estimates) is read for the vintage comparison. Its growth is close to VGRdL Revision 2005 (former territory, new fixed assets, 1971–1990: +0.03 pp a year on average; Germany, 1992–2002: +0.16) and farther from StaLa (former territory −0.36; Germany −0.39). Not used as a donor.
  - *Addition 2026-11-05 (full Revision-2005 run, verified from the raw file):* last year with `P51` (`V` and `C`) and `B1_GE`/`C` for the 16 ADH donors: AUS 2008, all others 2010. The arm-1 donor data would therefore allow a post-period to 2008; the Revision-2005 run ends in 2006 because of the shock-country rule over 2007–2008 and arm 2's STAN coverage (below; `SCM_Main/README.md` §1, "Treated vintage").
  - *Addition 2026-11-07 (read-only check against VGRdL Revision 2005, verified):* `DEU` `P51`/`C` is **full GFCF** (Bruttoanlageinvestitionen including the used-asset balance), not new fixed assets. 1991–1995 it equals the Germany column of r1b3 table `1.` (calculation status August 2010) exactly (1991: 356,750 million EUR; new assets 363,930); 1996–2002 it is 0.02–0.65% lower, 2003–2008 1.2–2.5% lower, so it is a Destatis vintage close to but not identical with VGRdL August 2010 (national base year 2005; exact release not identified). It is 2.0–5.6% below Revision-2005 new assets in every year 1991–2008. 1970–1990 (status `E`) lie 13–15% above Revision-2005 former-territory new assets and 16% above StaLa former-territory GFCF, i.e. OECD estimates on the level of unified Germany, not West German data. Check script: session scratchpad `oecd_vs_vgrdl.R` (not in the repository).
- **STAN ISIC Rev. 3/older extract:** about 64,423 observations, 33 countries, 1970–2010. Industry-level national-currency series including output/value added and GFCF measures, with availability varying by country-industry. Path: `SCM_Main/Data/Raw/OECD/OECD,DF_STAN08BIS,,filtered,2026-09-17 10-56-21.csv`. *Clarification 2026-10-05 (verified):* the local filtered file holds the variables `PROD`, `PRDK`, `PRDP` (production, i.e. gross output) and `GFCF`, `GFCK`, `GFCP`; it contains **no value-added variable** and therefore no GDP-like series.
  - *Addition 2026-11-04 (`SCM_Main/R/49_vintage_check.R`, verified):* `DEU` (1991–2009) `GFCF` and `GFCK` by branch equal VGRdL Revision-2005 Germany **new fixed assets** (Neue Anlagen; r1b3 2.k, 6.k) for 0199, 0105, 1041 + 4500 (aggregated as in `SCM_Main/R/11_data_donors.R`) and 5099 in 1991–2002: relative difference 0 at current prices, 0.00 pp in volume growth. STAN thus reports Germany's new fixed assets by branch, from the Revision-2005 vintage, under its GFCF variables (0199 in 1991: 363,930 million EUR, against Revision-2005 GFCF of 356,750). Not used as a donor.
  - *Addition 2026-11-05 (full Revision-2005 run, verified from the raw file):* last year with positive `GFCF` and `GFCK` in every arm-2 branch (0199, 0105, 1041, 4500, 5099) for the STAN-8 donors: AUS 2006 (both variables); NLD 2008; ITA `GFCF` 2009 but `GFCK` 2007 in at least one branch; AUT, BEL, ESP, NOR, USA 2009. With all eight donors, arm 2 therefore cannot run past 2006.
  - *Addition 2026-11-07 (read-only check, verified):* the file also holds **`DEW` (West Germany, 1970–1991)**, all six variables for 16 branches. `DEW` `GFCF` equals VGRdL Revision-2005 r3b1 tables 15.1–15.4 (**new fixed assets**, former territory **including Berlin-West**, current prices) exactly: total 0199, agriculture 0105, producing industry 1041 + 4500, services 5099 (relative difference 0 in every year). It is 0.9–2.7% above StaLa former-territory full GFCF (`BAI_NAnl_jew.xls`, sheet `BAI`) and within 0.3% of StaLa former-territory new assets. So, as for `DEU` from 1991, STAN's West German GFCF variable holds Revision-2005 new fixed assets. Volumes (`GFCK`) were not compared. Not used in any analysis. Check scripts: session scratchpad `oecd_vs_vgrdl.R`, `dew_branches.R`.
- **STAN modern extract:** about 49,465 observations, 38 countries, 1970–2019. Output and GFCF measures by activity, with current-price and volume concepts depending on measure. Path: `Archive/Exploratory/Data/Raw/OECD/OECD.STI.PIE,DSD_STAN@DF_STAN,1.0,filtered,2026-09-16 17-52-17.csv`.
  - *Addition 2026-09-27:*
    - **Release:** per the file's own `STRUCTURE_NAME`, this is the *STAN Database for Structural Analysis, 2020 edition* (dataflow `OECD.STI.PIE:DSD_STAN@DF_STAN(1.0)`), classified by ISIC Rev. 4 / SNA 2008.
    - **Copy in `SCM_Main`:** `SCM_Main/Archive/Data/OECD.STI.PIE,DSD_STAN@DF_STAN,1.0,filtered, 2020 vintage.csv` (moved there from `SCM_Main/Data/Raw/OECD/` by the user on 2026-09-27, to keep unused inputs out of the raw folder) is a renamed, **byte-identical** copy (MD5 `d28e6493e74b86c9f3104b2ba3807442`, 49,466 lines including the header).
    - **Not used:** no `SCM_Main` script reads it. On 2026-09-26 the user decided that arm 2 uses STAN08BIS, because it follows ISIC Rev. 3 / SNA93 like the treated data and has a total-services series (`project_context.md`, 2026-09-26).
- **STAN documentation (added 2026-09-27):** Horvát, P. and Webb, C. (2020), *The OECD STAN Database for industrial analysis: Sources and methods*, OECD Science, Technology and Industry Working Papers 2020/10, https://doi.org/10.1787/ece98fd3-en.
  - 55 pages. Covers the evolution from STAN ISIC Rev. 2 to ISIC Rev. 4 / SNA08, the industry aggregates, the variable definitions and the estimation methods.
  - Path: `SCM_Main/Archive/Data/STAN 2020 Documentation.pdf` (moved from `SCM_Main/Data/Raw/OECD/` on 2026-09-27) (MD5 `ee2b68bfe780671f7b8675a57414bd63`; file timestamp 2026-09-26; download date and source not recorded).
  - It documents the 2020 edition above. For STAN08BIS, only the history in §1.2 of the paper applies.
- **Modern OECD expenditure table:** a much larger national-accounts expenditure download, retained in the archive at `Archive/Investment Data/OECD.SDD.NAD,DSD_NAMAIN10@DF_TABLE1_EXPENDITURE,2.0+all.csv`.

### 3.4 wiiw/COMECON full extract

- **Variables:** 64 indicators/indicator families across 74 columns: resident population and demographic change; global social product; national income by production/expenditure; GDP by production/expenditure; gross investment; employees and productivity; wages and money income; gross, industrial and agricultural production; retail trade/prices; and related socialist-accounting series. The file contains 95 distinct unit labels, including current/constant national currency, indices, physical measures and per-capita values.
- **Years:** 1944–1993 overall; coverage is sparse and series-specific.
- **Units/geography:** Albania, Bulgaria, CMEA aggregate, Czechoslovakia/CSSR, GDR, Hungary, Poland, Romania, USSR and Yugoslavia.
- **Paths:** the following three CSVs are byte-identical local copies of the same 8,343-row full extract:
  - `Archive/COMECON Dataset/BulkDownload_COMECON_Gross-investment_2026-09-12-16_52_10.293945.csv`
  - `Archive/COMECON Dataset/BulkDownload_COMECON_Gross-domestic-product-production-approach_2026-09-12-16_51_53.04235.csv`
  - `Archive/COMECON Dataset/BulkDownload_COMECON_Gross-domestic-product-expenditure-approach_2026-09-12-16_51_22.765594.csv`
- **Prepared inventory:** `Archive/Exploratory/DDR_Pilots/DDR_SCM_Assessment/COMECON_GDP_DONOR_CHECK/wiiw_comecon_full_2024-11.csv` and its audit/source-inventory files document the November 2024 vintage and selected series.

### 3.5 Penn World Table 11.0

- **Variables:** 51 columns: identifiers/currency; expenditure- and output-side real GDP at chained/current PPPs; population, employment, hours and human capital; consumption, domestic absorption, capital stock/services and TFP; national-price GDP/consumption/absorption/capital/TFP; labour share, internal rate of return and depreciation; exchange rates and price levels; data-quality flags; and current-PPP expenditure shares for consumption, investment, government, exports and imports.
- **Years:** 1950–2023, with country/variable-specific missingness.
- **Units/geography:** 13,690 country-year rows for 185 countries; monetary PPP variables are principally million 2021 US dollars, with national-price indices, shares, rates and price-level ratios as documented in the workbook.
- **Primary local path:** `Archive/Exploratory/DDR_Pilots/East_GDP_SCM_Pilot_v2/sources/pwt/pwt110.xlsx`.
- **Documentation/audit:** `Archive/Exploratory/DDR_Pilots/East_GDP_SCM_Pilot_v2/sources/pwt/retrieval.json`, `Archive/Exploratory/DDR_Pilots/East_GDP_SCM_Pilot_v2/audit/pwt_release_info.csv`, and `Archive/Exploratory/DDR_Pilots/East_GDP_SCM_Pilot_v2/audit/pwt_variable_legend.csv`.
- **Mirror:** `Archive/Exploratory/DDR_Pilots/East_GDP_SCM_Pilot/sources/pwt/pwt110.xlsx`.

### 3.6 Penn World Table investment-share extract

- **Variable:** `csh_i`, share of gross capital formation at current PPPs, plus country/year identifiers.
- **Years:** 1950–2023.
- **Units/geography:** 185 countries.
- **Path:** `Archive/Investment Data/2026-09-06T10-00_export.csv`.

### 3.7 Laeven and Valencia (IMF) systemic banking crises database, 2026 release

- **Added:** 2026-09-25. The user placed the file in the folder; the exact download date and URL are not recorded.
- **Source:** data file accompanying Laeven, L. and Valencia, F. (2026), "Systemic Banking Crises: 1970-2025" (IMF). The sheet cites as sources the WEO, IFS, IMF staff reports, IMF Financial Soundness Indicators, Laeven and Valencia (2020) and the authors' calculations.
- **Path (raw, read-only):** `SCM_Main/Data/Raw/IMF/SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx` (MD5 `1091086dcf7f57aa0cbe92bdaecbec2d`).
- **Sheets:** `CRISES`, `Crisis Resolution and Outcomes`, `Resolution Details`. Only `Crisis Resolution and Outcomes` has been checked.
- **Variables (sheet `Crisis Resolution and Outcomes`):** one row per crisis (164 rows) with:
  - country, start year, end year;
  - output loss (footnote 1/: cumulative deviation of real GDP from its HP trend, λ = 100, fitted over [T−20, T−1], summed over [T, T+3], in % of trend GDP);
  - fiscal costs gross and net (% of GDP) and fiscal cost (% of financial-sector assets);
  - peak liquidity, liquidity support, peak NPLs (% of loans), increase in public debt.
- **Markers:**
  - `5/` = crisis duration truncated at 5 years; it is also attached to some country names.
  - `6/` = borderline case.
  - `…` / `...` = not available.
- **Coverage:** crisis starts 1970–2023; worldwide.
  - Among the ADH-16 donors, crises starting 1970–2002 are: Spain 1977 (output loss 58.5%), United States 1988 (0%), Norway 1991 (5.1%) and Japan 1997 (45.0%).
  - Also listed: Finland 1991 (69.6%) and Sweden 1991 (32.9%).
- **Limitations:**
  - This is a systemic-crisis definition. Non-systemic banking stress (for example Australia or Denmark around 1990, which appear in JST/GMD) is not listed.
  - Output loss is a statistical construct that depends on the HP-trend window.
  - Licence and terms of use were not checked.
- **Derived use:** `SCM_Main/R/15_shock_countries.R` produces `SCM_Main/Data/Prepared/shock_countries.csv` (section 6).
  - *Correction 2026-11-16 (user decision, lean project):* no script reads this file any more. `15_shock_countries.R` and its prepared CSVs (`shock_countries.csv`, `imf_crises_in_window.csv`, and in `vintage_rev2005/` also `shock_window.csv`) were moved to `SCM_Main/Archive/lean_2026-11-16/`. The thesis cites the database directly and states that Japan (1997 crisis, output loss 45.0%) is the only ADH donor affected in the post-period. The raw file stays in place, unchanged.

### 3.8 CEPII TRADHIST v4 — bilateral trade and GDP (added 2026-09-26; rewritten 2026-09-27)

- **Source:** CEPII TRADHIST, version v4. Fouquin, M. and Hugot, J. (2016), "Two Centuries of Bilateral Trade and Gravity Data: 1827-2014", CEPII Working Paper 2016-14. Official page: https://www.cepii.fr/cepii/en/bdd_modele/bdd_modele_item.asp?id=32.
- **Provenance (user-reported, 2026-09-27):** the user could not download the file from the CEPII website because of a website error. They copied it instead from the Price of War replication package (Federle, Meier, Müller, Mutschler and Schularick; §4.3).
  - That package's README lists "CEPII TradHist (v4)", file `TRADHIST_v4.dta`, as included. It was downloaded from https://www.cepii.fr/DATA_DOWNLOAD/TRADHIST/TRADHIST_v4.dta and accessed on 13 January 2025.
  - **Verified 2026-09-27:** the package copy `External/Price of War Data/data/01_raw/cepii/TRADHIST_v4.dta` has the same MD5 as the `SCM_Main` copy.
- **Path (raw, read-only):** `SCM_Main/Data/Raw/CEPII/TRADHIST_v4.dta` (MD5 `68e744a008332cb79bfe002e33a0bef2`, 1.1 GB; 2,502,427 rows; Stata 13+ format, read with `haven`). The user copied it here on 2026-09-26.
- **Content (per the Price of War README):** bilateral annual nominal trade flows, country-level total imports and exports, nominal GDP, exchange rates and bilateral gravity variables, for 1827–2014.
- **Columns used:**
  - `iso_o`, `iso_d`, `year`;
  - `FLOW` (trade flow) and `SOURCE_TF` (its source);
  - `GDP_o` (exporter nominal GDP, current GBP) and `SOURCE_GDP_o` (WDI for all ADH-16 donors and LUX in 1985–1989).
- **Units:** `FLOW` is nominal merchandise trade in **current British pounds** per the CEPII TRADHIST documentation. This is not verified from a local codebook; plausibility check: France → West Germany 1988 = £17.0 bn.
- **Germany codes:** `WDEU` and `EDEU` up to 1990, `DEU` from 1991. The spillover rule uses `WDEU` for 1985–1989.
- **Trade sources (`SOURCE_TF`) for the rule's data:** all 160 ADH-16 × `WDEU` dyad-years 1985–1989 (both directions) are non-missing. 150 come from `DOTS_IP` (IMF DOTS, importer-reported) and 10 from `ESP TENA JUNGUITO` (the Spain pairs). These counts were first established on the bilateral extract (see the note at the end), whose flows and source codes match v4 for these dyad-years.
- **Belgium–Luxembourg (verified in v4, 2026-09-26):**
  - All `LUX`↔`WDEU` flows are missing in 1985–1990, while `BEL`↔`WDEU` flows exist. `DEU`↔`LUX` flows appear from 1991 (source `COW`).
  - TRADHIST therefore cannot separate Belgium and Luxembourg in trade with West Germany before 1991. `BEL` is taken as Belgium-Luxembourg, which is consistent with DOTS reporting but inferred rather than documented in the file.
  - `GDP_o` of `BEL` is Belgium only; `LUX` has its own GDP.
- **Licence:** Etalab Open License 2.0 (public domain), per the Price of War README.
- **Limitations:** merchandise goods only (no services).
- **Derived use:** `SCM_Main/R/16_trade_exposure.R` → `SCM_Main/Data/Prepared/trade_exposure_wdeu.csv`, `trade_exposure_wdeu_yearly.csv` (section 6).
  - *Correction 2026-11-16:* `16_` now writes only `trade_exposure_wdeu.csv` (columns `donor`, `mean_trade_share_percent`, `min_trade_share_percent`, `max_trade_share_percent`, `trade_exposed`). Shares and the exposed set (BEL, NLD, AUT, CHE) are identical to the earlier file. `trade_exposure_wdeu_yearly.csv` was moved to `SCM_Main/Archive/lean_2026-11-16/Data/Prepared/`.
  - *Correction 2026-11-16 (fourth simplification):* `16_` no longer writes `min_trade_share_percent` and `max_trade_share_percent` (unread); the file keeps `donor`, `mean_trade_share_percent` and `trade_exposed`, with the same values. Takes effect at the next run of `16_`.
- **Note on a removed entry (2026-09-27, user decision):**
  - Until 2026-09-27 this section catalogued a smaller bilateral extract, `SCM_Main/Data/Raw/CEPII/TRADHIST_BITRADE_BITARIFF_2.xlsx` (MD5 `0e610c951cfe6b77cd163fd7e91bd9cb`; flows only, 1971–2000, no GDP).
  - It was superseded by v4 on 2026-09-26 and was never read by any script. The user has since deleted it, and its extract-specific details were removed from this catalogue.
  - The full earlier entry remains in the Git history (commit `1ff8592`).

### 3.9 Annual nominal long-term interest rates for the SCM (prepared 2026-10-04)

- **Sources and release:** OECD Economic Outlook 119 SDMX dataflow `OECD.ECO.MAD:DSD_EO@DF_EO(1.5)`, annual `IRL` “Long-term interest rate on government bonds”; European Commission AMECO Spring 2026, `ILN` “Nominal long-term interest rates”. The OECD file name records an export on 2026-10-04 at 15:59:02; the user supplied the AMECO extract in the same session, but its individual CSV does not encode an exact retrieval time. The README's explorer instructions and links document the provider selections.
- **Raw paths (read-only):** `SCM_Main/Data/Raw/Bond Yields/OECD.ECO.MAD,DSD_EO@DF_EO,1.5,filtered,2026-10-04 15-59-02.csv` (SHA-256 `9807D4A67BC1E30CB209DF08248D80CB1223F961CA414B1A51125087DBB614C8`); `SCM_Main/Data/Raw/Bond Yields/ameco0_csv/AMECO13.CSV` (SHA-256 `83B941EEDE9D69736EA7C18FE60B680EB5CE039C3E603F175D3E67F7D47B1366`). The second is part of the user-supplied extracted AMECO CSV package.
- **Units/geography/coverage:** One annual nominal rate per unit-year. OECD `IRL` is reported as “Points”, numerically percentage points: all 15 non-Greek ADH donors have complete 1970–1988 observations (285 rows). AMECO `ILN` is in percent: `D_W` West Germany has 1970–1988 (19), `GRC` Greece has 1973–1988 (16), with 1970–1972 unavailable. The raw files contain additional years, areas or series; the prepared file intentionally stops at the final pre-treatment year 1988. `D_W` is mapped to the project's `DEW_WEST10` treated-unit code for predictor use; exact territorial equivalence with West10 excluding West Berlin has not been established.
- **Derived path and transformation:** `SCM_Main/R/18_prepare_bond_yields.R` reads the two raw CSVs without changing them and writes `SCM_Main/Data/Prepared/long_term_interest_rates_annual_1970_1988.csv` (320 observed unit-years, 17 units). It filters the two named series to 1970–1988, maps area codes, and retains the published numeric rates without interpolation, rescaling or averaging. The file carries source dataset, series, area and unit columns. It is complete for all 17 units in both the previously discussed four-year windows (1980–1983 and 1985–1988) and the existing main covariate windows (1976–1983 and 1981–1988). No estimation script reads this file yet. *Update 2026-10-05:* read by `SCM_Main/R/12_data_covariates.R` (`read_long_term_rates()`); `13_build_panel.R` adds it to the prepared panels as `long_term_rate` and builds the SCM covariate `real_long_rate` = `long_term_rate` − ADH `infrate` (CPI inflation, same year; an ex-post real rate, complete 1973–1988 for every unit). Used in the covariate set "investment" (user decision 2026-10-05; `SCM_Main/README.md` §2); windows clipped to 1973–1988 (`covariate_available_years`). The raw files are in the input registry (`00_setup.R`: `oecd_eo119_long_term_rates`, `ameco_long_term_rates`).
  - *Correction 2026-11-16 (lean project):* `18_prepare_bond_yields.R` and the prepared CSV are archived (`SCM_Main/Archive/lean_2026-11-16/`). `SCM_Main/R/12_data_covariates.R` (`read_long_term_rates()`) now reads the two raw files directly with the same filters (OECD `IRL`, annual, 15 non-Greek ADH donors; AMECO `ILN` for `D_W` and `GRC`), 1970-1988; the 320 unit-years are identical to the archived CSV.
- **Comparability and use limits:** OECD explicitly labels its series a government-bond rate, while AMECO's `ILN` is a nominal long-term rate; the instruments and construction are not documented as identical here. Sovereign yields are a proxy, not firms' actual borrowing costs. The earlier 1980-start assessment referred to a narrower download and is superseded for annual data availability by this broader local OECD export. The original 1980 in-time placebo's 1972–1979 eight-year window would still lack Greece 1972. Licence/redistribution conditions were not checked.

### 3.10 AMECO real GDP growth and unemployment rate for the SCM (added 2026-10-05)

- **Source and release:** European Commission AMECO, Spring 2026 release, local all-CSV extract (the same package as §3.9). `OVGD` "Gross domestic product at 2020 reference levels" (constant prices, national currency, Mrd; code `<unit>.1.1.0.0.OVGD`, file `AMECO6.CSV`); `ZUTN` "Unemployment rate: total :- Member States: definition EUROSTAT" (percent of the active population; code `<unit>.1.0.0.0.ZUTN`, file `AMECO1.CSV`). Retrieval: supplied by the user on 2026-10-04 with the §3.9 extract.
- **Raw paths (read-only):** `SCM_Main/Data/Raw/Bond Yields/ameco0_csv/AMECO6.CSV` (SHA-256 `F840295F132BC5A68DF4B120B35928B3ADBF98332C0909C89C9F01B2EAC60AE9`); `SCM_Main/Data/Raw/Bond Yields/ameco0_csv/AMECO1.CSV` (SHA-256 `5919EAF3B8242B98DD028B631C5917DAAD5A1F46865CBA1305809BB5E3F73A97`). In the input registry of `SCM_Main/R/00_setup.R` as `ameco_real_gdp` and `ameco_unemployment`.
- **Units/geography/coverage:** `D_W` "West Germany" (mapped to the treated unit `DEW_WEST10`) and the 16 ADH donors (ISO3). `OVGD` complete 1960–1991 for all 17. `ZUTN` complete except Great Britain 1970 and Norway 1971 (AMECO missing marker ":"), so complete 1972–1988 for all units. AMECO's West Germany is the former Federal Republic; its equivalence to West10 (without West Berlin) is not established. Cross-country definitions of unemployment follow Eurostat for Member States and national definitions otherwise (not harmonized here).
- **Derived path and transformation:** `SCM_Main/R/19_prepare_ameco_macro.R` writes `SCM_Main/Data/Prepared/ameco_macro_annual_1970_1988.csv` (17 units × 1970–1988 = 323 rows): `real_gdp_growth_pct` = 100 × (OVGD_t / OVGD_{t−1} − 1), total GDP, complete 1970–1988; `unemployment_rate_pct` as published. Checks: one row per unit and series, complete grid, unique keys, the two expected missing values only, plausibility bounds. No interpolation or imputation. Read by `12_data_covariates.R` (`read_ameco_macro()`); `13_build_panel.R` adds `real_gdp_growth` and `unemployment_rate` to the panels (NA outside 1970–1988).
- **Use:** `real_gdp_growth` is a predictor of the covariate set "investment" (accelerator; user decision 2026-10-05). `unemployment_rate` is never a predictor; it is reported in the balance table as an untargeted characteristic (role "untargeted"). Licence/redistribution conditions not checked.
- *Update, later on 2026-10-05 (user decision):* AMECO real GDP growth is **no longer used**. Its column remains in the prepared file, which is unchanged, but is not read into the panels; the unemployment rate is still used.
  - **Reasons:** AMECO was downloaded for the bond yields (§3.9). Its pre-1995 values are mechanical backcasts that apply growth rates from older vintages (ESA 95, ESA 79) to the earliest current-standard level, by AMECO's own account "not of the same quality" (Reference Metadata, DG ECFIN, retrieved 2026-10-05). Its `D_W` series equals the old SNA93 "Germany" series, i.e. West Germany including West Berlin.
  - **Replacement:** OECD SNA93 `B1_GE`/`V` for the donors and StaLa West10 for the treated unit (summary table row "Real GDP").
  - *Later on 2026-10-05 (user decision):* the unemployment rate (`ZUTN`) is **dropped** as well, so nothing from §3.10 is used any more. `19_prepare_ameco_macro.R` and `Data/Prepared/ameco_macro_annual_1970_1988.csv` are kept unchanged but are not called by the pipeline.
  - **Unaffected:** AMECO's main use, the long-term interest rate `ILN` for West Germany (1970–1988) and Greece (1973–1988), §3.9. The OECD Economic Outlook file has `IRL` for DEU only from 1991 and for GRC only from 1995 (verified 2026-10-05), so AMECO is the project's only source for these two units' pre-1989 rates. They feed `real_long_rate`, a predictor of the covariate set "investment".
- *Update 2026-10-06 (user decision):* the derived file `SCM_Main/Data/Prepared/ameco_macro_annual_1970_1988.csv`, its script `SCM_Main/R/19_prepare_ameco_macro.R` and the loader `read_ameco_macro()` (`12_data_covariates.R`) were **removed**; both files remain in the Git history (last in commit `fc4a322`). The two raw files above are untouched, but `ameco_real_gdp` and `ameco_unemployment` are no longer in the input registry of `00_setup.R`, so run records no longer list them. The entry above is kept as the record of what the file contained. `18_prepare_bond_yields.R` (§3.9) does not use any of them; rerun on 2026-10-06, it wrote a byte-identical `long_term_interest_rates_annual_1970_1988.csv` (MD5 `fbac10953f963e17553614c89e36c99b`).

## 4. Third-party replication packages

### 4.1 Abadie, Diamond and Hainmueller (2015) German reunification

- **Dataset:** 748 country-year observations: 17 countries × 44 years.
- **Years:** 1960–2003.
- **Units/geography:** Australia, Austria, Belgium, Denmark, France, Greece, Italy, Japan, Netherlands, New Zealand, Norway, Portugal, Spain, Switzerland, United Kingdom, United States and West Germany.
- **Variables:** `index`, `country`, `year`, GDP per capita at PPP in current international dollars (`gdp`), inflation (`infrate`), trade share (`trade`), secondary schooling (`schooling`), investment-rate period averages (`invest60`, `invest70`, `invest80`), industry share (`industry`), population in thousands (`pop`) and a FRED deflator (`deflator_fred`).
- **Primary paths:** `External/Abadie et al 2015 Replication Data/repgermany_updated.dta`, `README.md`, `README.txt`, and `codebook_repgermany_updated.md` in the same directory.
- **Mirror:** `Archive/Investment Data/Abadie et al 2015 data/` and self-contained analysis copies.
  - *Added 2026-09-26:* `SCM_Main/Data/External/Abadie et al 2015/repgermany_updated.dta` is byte-identical to the primary file (MD5 `526b7cecc95926ea4d816607ab15b43a`). It is read by `SCM_Main/R/12_data_covariates.R` (`read_adh_covariates()`).
- **Provenance and citation (added 2026-09-26, from the archive `README.md`):** the `_updated` file comes from the authors' erratum replication archive of February 2026. It is the original Dataverse data (Hainmueller 2014, https://doi.org/10.7910/DVN/24714) plus `pop` (OECD Health Data 2006) and `deflator_fred` (BEA via FRED, `A191RD3A086NBEA`). Cite ADH (2015, *AJPS* 59(2), 495–510) and the Dataverse record. The underlying sources are listed per variable in the codebook.
- **Structure checked 2026-09-26:** `invest60/70/80` hold one value per country, on the 1980 row. `schooling` is complete for all 17 units at 1960–1990 (every 5 years). `industry` is complete over 1971–1989. `gdp`, `trade` and `infrate` are complete over 1970–1989. The West Germany row's `pop` jumps from 63,254 (1990) to 79,984 thousand (1991), so from 1991 the row is unified Germany. `trade` is missing for West Germany from 1991.
  - *Correction, same day (territory check against StaLa GDP and GDP per resident):* the sentence above holds for `pop` only.
    - ADH document no territory for West Germany.
    - `pop` equals the former territory including Berlin-West through 1990 (within about 0.1%) and unified Germany from 1991.
    - `gdp` does **not** switch: 1990–91 growth is +5.6%, against +6–7% for the old Länder and −6.8% for Germany. It continues as a West German series, and whether it includes Berlin is not identifiable.
    - Before 1990, whether `gdp` covers the former territory or West10 is not identifiable either: the two differ by 0.3% per resident, while ADH's implied PPP is about 5% off the OECD PPP.
    - The other covariates are national series with no documented territory.

### 4.2 Glitz and Meyersson — Industrial Espionage and Productivity

- **Coverage:** primarily East/West German industry over 1950–1989; patents/products/trade mainly 1970–1989; international trade source extends 1962–2000; EU KLEMS panels depend on release.
- **Main data families:**
  - Heske GDR/FRG industry GVA, workers and GFCF, raw branch panels and imputed four-sector versions.
  - GDR statistical-yearbook product output and exports (1970–1989).
  - West-German DPMA/EPO patents and annual East-German patent files (1970–1989).
  - World Trade Flows and SITC-to-ISIC concordance.
  - EU KLEMS value added, labour, capital and factor shares; PWT depreciation; ANBERD R&D; German/US price series.
  - Keyword/vocabulary/training data used for machine allocation and many `regdata_*.dta` analysis variants.
- **Restricted component:** SIRA industrial-espionage microdata are described but not redistributed; access requires a separate application.
- **Full package:** `External/Glitz, Albrecht, and Meyersson, Erik. Data and Code for Industrial Espionage and Productivity/`.
- **Authoritative inventory:** `External/Glitz, Albrecht, and Meyersson, Erik. Data and Code for Industrial Espionage and Productivity/README.pdf`.
- **Raw source folder:** `.../Rawdata/`; prepared/analysis files: `.../Data/`; related appendix: `External/Online Appendix Glitz 2020 Industrial Espionage and Productivity.pdf`.
- **Smaller curated subset:** `External/UniqueData_Glitz and Meyersson. Data and Code for Industrial Espionage and Productivity/`. It contains:
  - GDR yearbook output: 22,567 product-unit-sector-year rows, 1970–1989.
  - GDR yearbook exports: 9,522 product-unit-sector-year rows, 1970–1989.
  - Five 40-row imputed four-sector panels for GDR workers/GFCF and FRG GVA/workers/GFCF, 1950–1989.
  - Six raw branch panels for GDR/FRG workers, GVA and GFCF, generally 1950–1989; workers are in thousands and value/investment series in million 1995 euros.

### 4.3 Price of War replication package

- **Purpose:** global war/conflict, trade, macroeconomic, mortality, political-institution and geospatial data with processed panels and final exports.
- **Full package:** `External/Price of War Data/`.
- **Authoritative source inventory and citations:** `External/Price of War Data/README.md` (also `README.pdf`). This should be consulted for exact source versions, transformations and licenses.
- **Raw sources under `data/01_raw/`:**
  - Caldara–Iacoviello Geopolitical Risk Index (2024-11-18 vintage).
  - CEPII Gravity V202211 and TradeHist v4 (1827–2014).
  - Correlates of War: Direct Contiguity v3.2 (1816–2016), Intra-State War v5.1, Inter-State War v4.0, Extra-State War v4.0, National Material Capabilities v6.0 (1816–2016), and Territorial Change v6 (1816–2018). Material-capability variables include total/urban population, iron and steel, energy, military personnel/expenditure and CINC.
  - Global Macro Database 2025_01: 46 macro variables, 243 countries, historical coverage reaching 1086–2024 with some projections to 2030.
  - Human Mortality Database, local vintage 2025-09-01: deaths/population/exposures/life tables in multiple age-period layouts for a large set of countries and subpopulations.
  - IMF Direction of Trade Statistics, local vintage 2025-09-03.
  - Long-Term Productivity database v2.6; Jordà–Schularick–Taylor Macrohistory R6; Maddison Project 2020; Measuring Worth dollar–pound exchange rate.
  - Our World in Data population and children born per woman; populist leaders/economy data; manually matched population/site data.
  - UCDP Battle-Related Deaths, Dyadic, GED and UCDP/PRIO Armed Conflict, all v24.1.
  - V-Dem country-year full data v15.
  - World Bank WDI: GDP and GDP per capita in constant 2015 USD, CPI inflation and population.
- **Processed files:** `External/Price of War Data/data/02_processed/` contains constructed macro, GDP, population, mortality, trade/gravity, war, site, military and political panels.
- **Final tables/figures/data exports:** `External/Price of War Data/data/03_exports/`.
- **License caveat:** several COW datasets are download-by-script rather than redistributed locally; availability in the README does not guarantee a local raw file.

### 4.4 Abadie and L'Hour (2021) penalized synthetic control — `pensynth` repository

- **Content:** mainly code (R functions, R application scripts, Matlab simulations, Python pure-synthetic-control algorithm) for Abadie and L'Hour (2021), "A Penalized Synthetic Control Estimator for Disaggregated Data", *JASA*. Data: the Lalonde NSW treated / PSID control matrices of the paper's application (`data/X0.txt`, `X0_unscaled.txt`, `X1.txt`, `Y0.txt`, `Y1.txt`; 2,490 control and 185 treated rows; predictors age, education, married, black, hispanic, re74, re75, nodegree, NoIncome74, NoIncome75, scaled as in `examples/EXB_Lalonde.R`; outcome re78) and `data/downloadLalondeData.R`.
- **Use in this project:** method reference for the `psc` variant (`SCM_Main/README.md` §3, §9 pitfall 12). The Lalonde data are **not** used.
- **Status 2026-11-11 (user decision):** no longer used. The `psc` registry entry (never implemented) was removed from `SCM_Main/R/01_specifications.R`. The local clone is unchanged.
- **Provenance:** a git clone of <https://github.com/jeremylhour/pensynth>, local `HEAD` = `188009b` (2021-08-12, "cleaning before last submission"). The working tree lacks several files of that commit (e.g. `examples/EXA_CaliforniaTobacco.R`, `ConfidenceIntervals.R`, the Geithner and voter-turnout examples, some simulation scripts); they remain readable with `git show HEAD:<path>`. Checked 2026-09-25 against the GitHub API: the remote has later commits up to 2025-03-01; the core functions `wsoll1.R`, `regsynth.R`, `TZero.R` and `pensynth_parallel.R` are unchanged since `188009b` (the only later `functions/` commit, `baa9f95`, adds `DGP_Poly.R` and `estimator_OaxacaBlinder.R`).
- **Licence:** MIT, "Copyright (c) 2024 Jérémy L'Hour", added upstream in commit `3c17626` (2024-02-06). The local clone predates it and contains **no** LICENSE file; copied code must carry the upstream MIT notice.
- **Dependencies:** the R functions call `LowRankQP` (not installed, not in `renv.lock`), plus `doParallel`/`foreach` for the parallel versions.
  - *Update 2026-09-25:* `LowRankQP` 1.0.6 (CRAN, binary) installed into the project `renv` library and recorded in `renv.lock` (user approval). `doParallel`/`foreach` remain uninstalled; only the parallel helpers need them.
- **Primary path:** `SCM_Main/Data/External/Abadie and L'Hour replication set/pensynth/`.
- **Mirror:** `External/Abadie and L'Hour replication set/pensynth/` (identical except `.git/config`; `diff -rq`, 2026-09-25). Both folders also contain a `__MACOSX/` archive artefact.

### 4.5 Tian, Lee and Panchenko (2026) — OECD General Statistics extract (added 2026-09-26)

- **Status 2026-11-10 (user decision):** no longer used by the pipeline. The variants `mo_tian` and `mo_tian_1970` that matched these outcomes were removed from `SCM_Main`, with the loaders in `12_data_covariates.R` and `13_build_panel.R`. The files below are unchanged; the prepared file built from them was moved to `SCM_Main/Archive/simplification_2026-11-10/Data/Prepared/`. The paper is still cited for the concatenated multiple-outcome estimator.

- **Paper:** Tian, W., Lee, S. and Panchenko, V. (2026), "Synthetic Controls with Multiple Outcomes", *Econometrics Journal* 29(3), 343–359, https://doi.org/10.1093/ectj/utag005. Online appendix: `External/Tian et al 2026, Online Appendix.pdf`.
- **Dataset `all.xlsx`:** 5,484 rows, one sheet (`all`), long format (OECD export: `SUB`/`Subject`, `LOCATION`/`Country`, `YEA`/`Year`, `Unit`, `PowerCode`, `Reference Period`, `Value`, `Flags`). 94 subjects, 17 locations (ADH-16 plus `DEU`), 1985–1990. Unique by subject × location × year. Each subject has a single unit, multiplier and reference period. 24 subjects are complete for all 17 locations in all six years. Examples: CPI, GDP per capita, GFCF (**growth rate**, not a level), trade shares, tax revenue, triadic patents, population. Values are stored as published; `PowerCode` gives the multiplier. 585 values are flagged "estimated", 19 "break" and 12 "difference in methodology".
- **Provenance:** per the package `README.pdf`, "General Stats of 16 OECD countries 1985–1990 obtained from https://stats.oecd.org/". The package gives no retrieval date and no release. Cite the paper's replication package and OECD.
- **Comparability caveats:** DEU population is West Germany (62,063 thousand in 1989). *(Refined same day: it is identical to the ADH `pop` series, i.e. the former territory including Berlin-West. The territory of the other DEU subjects is not documented.)* ~~DEU total primary energy supply and electricity generation are of the magnitude of unified Germany (plausibility check of 2026-09-25, not verified against IEA).~~ *Withdrawn 2026-09-26 (user decision): there is no evidence for it, and Tian et al. use these variables in their paper; see `project_context.md`, 2026-09-26.* "Electricity generation" is labelled terawatt hours, but its values (DEU 1989: 557,397) are of the magnitude of gigawatt hours. The six years cannot cover the arms' pre-periods (1970/1976–1989). Long-term interest rates lack GRC, ITA and PRT.
- **Other files in the folder:** `repgermany.dta`/`.csv` are the original ADH Dataverse data (MD5 `83bb9922…` for the `.dta`), not the `_updated` file of §4.1.
- **Primary path:** `External/Replication Package Tian et al 2026/3-replication-package/Data_Germany/all.xlsx` (package code: `Germany.R`).
- **Mirror:** `SCM_Main/Data/External/Tian et al 2026/Data_Germany/` (byte-identical, MD5 of `all.xlsx` `436a1e01bc1d480960895ff260eda063`). *Renamed 2026-09-26 by the user from "Tian et al 2025" (which was kept as delivered) to match the 2026 citation.* It is read by `SCM_Main/R/12_data_covariates.R` (`read_tian_oecd()`, `tian_subject_catalog()`, `tian_outcomes_wide()`) as candidate multiple-outcome data. No registered specification uses it. *Update 2026-09-30 (user decision): the variant `mo_tian` now uses it. `tian_matching_variables()` builds Tian et al.'s nine matching outcomes of their German application as in `Germany.R` (per-capita electricity and patents over published `Population levels`; GDP per capita and trade openness from their `repgermany.csv`, identical in values to `repgermany.dta` and to the ADH `_updated` file in these columns, checked 2026-09-30) for 1985–1988, the pre-treatment years of the extract. Missing: private social expenditure, NOR 1986–1987 (left NA). Austria's private social expenditure has a break (2.26 in 1985, 0.62 in 1986–1989, 2.19 in 1990), kept as published. Output: `SCM_Main/Data/Prepared/tian_outcomes_1985-1988.csv` (section 6).*

## 5. Other archived data-bearing material

- `Archive/Trial Public Investment Financial Data.xlsx`: exploratory public-investment/financial workbook. Treat as a trial artifact, not an authoritative source, until its provenance and construction are checked.
- `Archive/Stat Monatshefte Rheinland Pfalz 1997.12.pdf`: December 1997 statistical monthly bulletin for Rhineland-Palatinate; table coverage is publication-specific.
- `Archive/OECD Surveys Germany/`: OECD Economic Surveys of Germany for 1991–1999, 2001, 2002, 2004, 2006, 2008 and 2010. These are data-bearing reference publications, not tidy datasets.
- `Archive/Investment Data/inlandsprodukt-revidiert-vierteljahr-2189027919004.pdf`: archived German national-accounts reference publication.
- Results and `.RData` objects below `Archive/Investment Data/` are historical project outputs. They should be used only with the corresponding scripts/method notes, not as independent sources.

## 6. Prepared and derived project data

These paths contain useful ready-to-analyse data, but they are **not independent source families**. Reuse them only after checking their local README/report, build script, input manifest and validation output.

| Project/path | Main prepared content | Typical coverage/units |
|---|---|---|
| `Archive/Exploratory/Data/Interim/` | Current interim datasets of the legacy workflow, built from the former root `Data/Raw/` sources | See adjacent scripts/metadata |
| `Archive/Exploratory/Comparison_GDR/` | GDR/FRG/Heske/Maddison comparison panels and diagnostics | Historical Germany, mainly pre-1991 |
| `Archive/Exploratory/DDR_Pilots/` | East-German/COMECON donor checks, source inventories, panels and pilot SCM outputs | East Germany/East5 and candidate donors |
| `Archive/Exploratory/SCM_Analysis East Germany/prepared/` | Current East-Germany SCM inputs and covariate components | East Germany/East5 plus OECD/COMECON donors; analysis-specific windows |
| `Archive/Exploratory/SCM_Analysis East Germany/audit/` | Coverage, definitions, source hashes and validation outputs | Metadata/audit records |
| `Archive/Exploratory/SCM_Analysis East Germany/SDID_log_levels/results/` | SDID on log GDP levels (East5 vs MPD 2010 donors) and the method comparison in log points | Derived estimation outputs; East5 level arbitrary, SDID level-invariant |
| `Archive/Exploratory/SCM_Analysis_GCFC/Data/Prepared/` | West10 sectoral new-fixed-assets outcome plus OECD donor/covariate panel | 1976–2002 analysis panel |
| `Archive/Exploratory/SCM_Analysis_GCFC/Output/Tables/` | SCM gaps, weights, predictor balance and ADH-style audits | West10 + selected OECD donors |
| `Archive/Exploratory/SCM_Analysis_GCFC/StaLa_Baseline/Data/Prepared/` | StaLa West10 total GFCF and new fixed assets (total and three branches); arm panels: GFCF vs OECD SNA93 `P51/V` (16 ADH donors) and new assets vs OECD STAN `GFCK` (8 donors), each with ADH covariates | West10 series 1970–2002, million EUR at 1995 prices; panels indexed to own 1970–1989 (arm 1) or 1976–1989 (arm 2) mean = 100 (changed 2026-09-22 from 1970–1988 / 1976–1988 with the switch to ADH timing) |
| `Archive/Exploratory/SCM_Analysis_GCFC/StaLa_Baseline/Output/` | Two-arm ADH baseline: SCM paths, weights, predictor balance, placebos, leave-one-out, in-time placebos; GFCF/new-assets descriptive bridge. `Output/Robustness/` (added 2026-09-22): arm-1 checks with start 1976 and with Japan excluded | West10 + 16 or 8 OECD donors (15 without Japan), 1970/1976–2002 |
| `Archive/Exploratory/SCM_Analysis_GCFC/StaLa_Baseline/Data/Prepared/Robustness/` | Arm-1 robustness panels (added 2026-09-22): start 1976 (own 1976–1989 mean = 100) and Japan excluded (own 1970–1989 mean = 100) | West10 + 16 / 15 SNA93 donors with ADH covariates |
| `Archive/Exploratory/SCM_Analysis_GCFC/StaLa_Baseline/Data/Prepared/Hybrid/` and `Output/Hybrid/` | Hybrid variant B for arm 2 (added 2026-09-22): the arm-2 panel plus `index_<branch>` columns holding each unit's agriculture, producing-industry and services index; hybrid-B models, audits and the baseline comparison | West10 + 8 STAN donors, 1976–2002, own 1976–1989 mean = 100 |
| `SCM_Main/Data/Prepared/` (added 2026-09-25) | `imf_crises_in_window.csv`: Laeven–Valencia crises reaching the post-treatment period (end ≥ 1989, start ≤ 2002) with output loss, flags and ADH-16/STAN-8 membership. `shock_countries.csv`: countries with at least one such crisis with output loss > 10% (40 countries; ADH-16: JPN only). Built by `SCM_Main/R/15_shock_countries.R`. *Corrections, same day:* the first version used crisis starts 1970–2002 (50 countries; ADH-16: ESP, JPN); the second required end ≥ 1990 (39 countries; without Panama). Both were superseded by user decisions. *Revision 2026-09-29 (first treated year 1989, user decision):* crises ending ≥ 1988 (the new last pre-treatment year) and starting ≤ 2002; 94 crises in the window (4 added: Madagascar 1988, Nepal 1988, Tanzania 1987–88, USA 1988, none with output loss > 10%); `shock_countries.csv` unchanged (40 countries; ADH-16: JPN only). | Country-level list; crises ending ≥ 1988 (≥ 1989 before 2026-09-29) and starting ≤ 2002 |
| `SCM_Main/Data/Prepared/<panel_id>.rds` (added 2026-09-26) | Prepared SCM panels built by `SCM_Main/R/13_build_panel.R` (`build_panels()`), one per arm × outcome measure × normalization window, e.g. `gfcf_total_index_1970-1989.rds`. Long format, one row per outcome × unit × year: `level_real` (treated: StaLa West10, million EUR at 1995 prices; arm 1 donors: SNA93 `P51/V`; arm 2 donors: STAN08BIS `GFCK`, producing industry aggregated by `aggregate_volumes()`), `investment_index` (real volume index, own normalization window = 100) and the ADH (2015) predictors. Each panel holds all outcomes and the full donor pool of its arm (arm 1: ADH-16; arm 2: STAN-8). ~~The treated unit's ADH covariates are NA from 1990 (README §9, pitfalls 5, 12).~~ *Correction, later on 2026-09-26 (user decision):* ADH covariates are kept as published for all years; the treated unit's values from 1990 on are unreliable (treatment, mixed territories) and must not be used (README §9, pitfalls 5, 12). ~~Nominal-rate panels are not built yet (no nominal StaLa loader).~~ *Correction, later on 2026-09-26:* rate panels `gfcf_total_rate.rds` and `new_assets_branch_rate.rds` now exist: `investment_nominal`, `gdp_nominal`, `investment_rate` = 100 × nominal investment / nominal total GDP (treated: StaLa; arm 1 donors: SNA93 `P51/C` / `B1_GE/C`; arm 2 donors: STAN `GFCF` / SNA93 `B1_GE/C`). Arm-1 baseline panel equals `StaLa_Baseline/Data/Prepared/panel_gfcf_sna93.csv` within 5e-13; arm 2 differs only for ESP/USA producing industry (STAN aggregation, 2026-09-26). *Addition 2026-09-28:* every panel also carries ADH `pop` (population in thousands, OECD Health Data 2006, from `repgermany_updated.dta`; complete 1965–2002). It is not a predictor; `20_est_synth.R` uses it only to weight the donor mean in the ADH Table 2 balance table (last pre-treatment year). The treated unit's `pop` is unified Germany from 1991 (README §9, pitfall 12). All other columns and rows are identical to the previous build (checked with R `identical()`). *Addition later on 2026-09-28 (user decision): the baseline index base is now 1976–1978 for both arms (`normalization_base` in `01_specifications.R`), so every index variant of an arm reads one panel: `gfcf_total_index_1976-1978.rds`, `new_assets_branch_index_1976-1978.rds`. `build_panels()` now writes 10 panels: these two; `gfcf_total_index_1970-1989` and `new_assets_branch_index_1976-1989` (variant `norm_preperiod`); `gfcf_total_index_1970-1974` (`norm_first_half`); the in-time placebo panels `gfcf_total_index_1970-1979`, `gfcf_total_index_1976-1982` and `new_assets_branch_index_1976-1982` (in-time normalization under review); and the two rate panels. Data columns of the rebuilt panels are unchanged; only the `panel_info` scaling label changed. Eleven older panel files in the folder are no longer produced by any specification: `gfcf_total_index_1970-1978`, `_1970-1983`, `_1970-1988`, `_1976-1981`, `_1976-1989`, `_1970`, `_1976`; `new_assets_branch_index_1976-1981`, `_1976-1986`, `_1976-1988`, `_1976`. They are kept pending the user's decision on deletion. *Addition later on 2026-09-28 (registry restructure):* in-time placebos now use the same base as the main run, so `build_panels()` writes 9 panels. `gfcf_total_index_1976-1982` is no longer produced (twelfth unused file). `gfcf_total_index_1970-1979` and `new_assets_branch_index_1976-1982` remain as the in-time panels of the whole-pre-period variants. *Deletion 2026-09-28 (user confirmation):* the 12 unused panel files listed above were deleted; `Data/Prepared/` now holds exactly the 9 panels `build_panels()` writes plus the four helper CSVs.* *Addition 2026-09-29 (user decisions: first treated year 1989; investment covariate):* every panel carries the new column `gfcf_share` = 100 × nominal GFCF / nominal total GDP (total economy): West10 StaLa nominal GFCF over same-vintage StaLa nominal GDP, donors OECD SNA93 `P51/C` over `B1_GE/C` (the arm-1 rate outcome; not OECD Germany); complete 1970–2002, NA 1965–1969. It replaces ADH `invest60/70/80` as predictor (ADH's 1980s ratio covers 1989); those columns stay in the panel as published (stored as shares for invest60/70, percent for invest80). All other columns of the rebuilt base and rate panels are identical to the previous build (checked with R `identical()`). `build_panels()` now writes 8 panels: `gfcf_total_index_1976-1978`, `new_assets_branch_index_1976-1978`, `gfcf_total_index_1970-1988` and `new_assets_branch_index_1976-1988` (`norm_preperiod`), the in-time panels `gfcf_total_index_1970-1979` and `new_assets_branch_index_1976-1982`, and the two rate panels. No longer produced (kept pending the user's confirmation of deletion): `gfcf_total_index_1970-1974`, `gfcf_total_index_1970-1989`, `new_assets_branch_index_1976-1989`. *Deletion 2026-09-30 (user confirmation):* these three files were deleted (recoverable from commit `99fd2bc`); `Data/Prepared/` now holds exactly the 8 panels `build_panels()` writes plus the four helper CSVs. *Deletion later on 2026-09-30 (user decision and confirmation):* the variant `norm_preperiod` was removed from the registry, so its panels `gfcf_total_index_1970-1988`, `new_assets_branch_index_1976-1988` and the in-time panels `gfcf_total_index_1970-1979`, `new_assets_branch_index_1976-1982` are no longer produced and were deleted (recoverable from commit `3ed1e04`). `build_panels()` now writes 4 panels: `gfcf_total_index_1976-1978`, `new_assets_branch_index_1976-1978`, `gfcf_total_rate`, `new_assets_branch_rate`; all 40 registered runs (every non-todo specification, its in-time placebo, and the 1985 holdout of `34_`) load them and pass `check_panel()`. *Update 2026-10-05 (user decision: arm-2 multiple-outcome runs over 1970–1988 without Austria):* a fifth panel, `new_assets_branch_index_1976-1978_from1970.rds`. It holds West10 plus **STAN-7** (STAN-8 without AUT, which has no STAN08BIS branch cells in 1970–1975), outcomes from **1970**, same sources, concepts, 1976–1978 index base and columns as the main arm-2 panel. It is built by the same `build_panels()` through `panel_scope()`: a specification that starts before its arm's first data year gets its own donor pool and start year, and `panel_id()` adds "_from<year>". Raw checks unchanged: complete GFCF and GFCK cells for every unit; STAN-7 has all 2,310 cells for 1970–2002. Validated: 1,216 rows (4 outcomes × 8 units × 1965–2002), unique keys, index complete 1970–2002, base mean 100, and all 20 shared columns identical to the main arm-2 panel for 1976–2002. The rebuild left the four earlier panels byte-identical. Used by `mo_concat_1970`, `mo_avg_1970`. *Update, later on 2026-10-05 (user decision; all five panels rebuilt):* `real_gdp_growth` now comes from OECD SNA93 `B1_GE`/`V` (donors) and StaLa West10 (derived) instead of AMECO, complete 1971–1988 (NA in 1970). New column `real_gdp_index`: real GDP, each unit's mean over the panel's normalization window = 100, 1970–1988, volume-index panels only (NA in rate panels). Verified against the pre-rebuild panels: identical rows and all other 20 or 21 columns; only `real_gdp_growth` changed (unchanged for AUT, CHE, GRC; West10 equals the StaLa derivation). *Addition 2026-10-08 (user decision: total GFCF and total Neue Anlagen both reported, not fitted, by the arm-2 multiple-outcome runs):* new column `total_gfcf` in the two arm-2 volume-index panels only (`new_assets_branch_index_1976-1978`, `..._from1970`): total GFCF, real, each unit's 1976–1978 mean = 100. West10 = StaLa real GFCF at 1995 prices (the arm-1 treated series, `13_` `west10_real_gfcf()`); donors = their STAN08BIS total GFCF (`GFCK`, industry 0199), the levels of `new_assets_total`. Complete from the panel's first outcome year (1976 / 1970) to 2002, identical in every outcome's rows; not in arm-1 or rate panels. No new raw source. Verified after the rebuild: West10's values equal the arm-1 panel's GFCF index and the donors' values equal their `new_assets_total` index (both exactly); all other columns, rows and `panel_info` entries of the two panels are identical to the pre-rebuild files (R `identical()`); the other three panels and all helper CSVs are byte-identical (MD5). Comparability: West10 measured as GFCF (national accounts, StaLa) against donor GFCF from the industry-based STAN compilation; for several donors STAN and SNA93 totals differ (BEL, ESP, NLD, AUT; context file 2026-10-08). *Update 2026-10-24 (user decision: switch to the log index; `01_specifications.R` `index_scale = "log"`):* three new volume-index panels, `gfcf_total_logindex_1976-1978.rds`, `new_assets_branch_logindex_1976-1978.rds` and `new_assets_branch_logindex_1976-1978_from1970.rds`, are now the estimation inputs. They equal the level-index panels except that `investment_index`, `real_gdp_index` and `total_gfcf` hold the **log index** L = 100 × ln(I / 100), log points, where I is the unchanged real index (each unit's arithmetic 1976–1978 mean = 100; `00_setup.R` `log_index()`, applied in `13_` `scale_index()`). Column names are kept; the scale is in the panel id (`logindex`), `panel_info$index_scale` ("log") and `panel_info$outcome_definition$scale`. No new raw source; concept, geography, sector coverage, price basis (real, 1995 prices / national constant prices) and normalization window are unchanged; only the scaling changes. Verified after the build: identical outcome × unit × year keys, units (17 / 9 / 8) and years 1965–2002 as the level panels; every other column identical; the three columns equal 100 × ln(level-index panel / 100) exactly (max difference 0), NA pattern unchanged; ranges arm 1 −47.4 to 102.1, arm 2 −98.9 to 116.0 log points; base-window means of L −1.33 to −0.003 (≤ 0 by Jensen's inequality). The level-index panels (`*_index_1976-1978*.rds`) stay in the folder for switching back (status: **superseded, kept**). The rate panels were rewritten with identical data; their `panel_info` gained `index_scale` (NA) and `outcome_definition$scale` ("level"). Copies of the level panels: `SCM_Main/Archive/level_index_2026-10-24/Data_Prepared/`. | West10 + 16 (arm 1) / 8 (arm 2) donors, 1965–2002; outcomes from 1970 / 1976; `_from1970` panel: West10 + 7 STAN donors, outcomes from 1970 |
| `SCM_Main/Data/Prepared/vintage_rev2005/` (added 2026-11-04; built 2026-11-04/05 by the full Revision-2005 run, `SCM_TREATED_VINTAGE=rev2005`) | Derived inputs of the additional Revision-2005 run only *(since 2026-11-07 the thesis's main run; §1.2, Revision-2005 entry)* (the default run neither reads nor lists them; `SCM_Main/R/00_setup.R` `prepared_input_files()`). Five panels built by `13_build_panel.R`, same layout and columns as the default panels, with West10 from VGRdL Revision 2005 (chain-linked volumes; nominal series at current prices; §1.2, Revision-2005 entry) and donors, ADH covariates, interest rates and trade shares as in the default panels: `gfcf_total_logindex_1976-1978_rev2005.rds` (714 rows), `gfcf_total_rate_rev2005.rds` (714), `new_assets_branch_logindex_1976-1978_rev2005.rds` (1,512), `new_assets_branch_rate_rev2005.rds` (1,512), `new_assets_branch_logindex_1976-1978_from1970_rev2005.rds` (1,344). `shock_countries.csv` and `imf_crises_in_window.csv` from `15_shock_countries.R` over the run's window (crises ending ≥ 1988 and starting ≤ 2006; 41 countries, the default list's 40 plus the Dominican Republic, 2003; ADH-16: JPN only, as for 2002), plus `shock_window.csv` (min_end 1988, post_end 2006, loss threshold 10), which 01_ `shock_donors()` checks. ADH covariates end in 2003 and are read to 2002 only (`13_` `adh_covariate_end_year`); they enter as pre-period predictors. Checks: all panels pass `check_panel()` for their users; country codes and years as intended (17 / 9 / 8 units). *Rebuilt 2026-11-05 (user decision: arm 1 of this run on Revision-2005 total new fixed assets, "everything pure"; §1.2, Revision-2005 entry):* West10's arm-1 values (`level_real`, `investment_index`; rate panel `investment_nominal`, `investment_rate`) are now total new fixed assets, and West10's `gfcf_share` is nominal new fixed assets / nominal GDP in all five panels; the `total_gfcf` column is no longer written to the two arm-2 log-index panels. Verified (in-memory rebuild against the previous files, and after the rebuild): no other column changed; rows 714 / 714 / 1,512 / 1,512 / 1,344 as before, no duplicate outcome × unit × year keys, units and years unchanged; arm 1's West10 index equals arm 2's West10 total in the `_from1970` panel over 1970–2006 (≤ 5e-14) and its rate equals arm 2's total rate over 1976–2006 (difference 0); the default panels in `SCM_Main/Data/Prepared/` are unchanged. | West10 + 16 (arm 1) / 8 (arm 2) donors, 1965–2006; outcomes from 1970 / 1976; `_from1970`: West10 + 7 STAN donors |
| `SCM_Main/Data/Prepared/ameco_macro_annual_1970_1988.csv` (added 2026-10-05; **removed 2026-10-06**, user decision, §3.10) | Built by `SCM_Main/R/19_prepare_ameco_macro.R` (removed with it) from AMECO `OVGD` and `ZUTN` (§3.10): real GDP growth (percent) and unemployment rate, West10 (`D_W`) + 16 ADH donors | 1970–1988; unemployment complete from 1972 |
| `SCM_Main/Data/Prepared/tian_outcomes_1985-1988.csv` (added 2026-09-30; **moved 2026-11-10** to `SCM_Main/Archive/simplification_2026-11-10/Data/Prepared/`, no longer built or read, user decision, §4.5) | Built by `SCM_Main/R/13_build_panel.R` (`build_tian_outcomes()`, via `12_data_covariates.R` `tian_matching_variables()`) from Tian et al.'s `all.xlsx` and `repgermany.csv` (§4.5). One row per unit (West10 row = Tian's/OECD "West Germany" (DEU), not West10; ADH-16 donors) and year, nine columns: `tian_social_exp_private` (private social expenditure, % of GDP), `tian_energy_per_gdp` (total primary energy supply per unit of GDP, toe), `tian_electricity_pc` and `tian_patents_pc` (published electricity generation and triadic patent families divided by published population levels; units as in `Germany.R`, constant factors irrelevant after standardization), `tian_gdp_growth` (real GDP growth, %), `tian_cpi_inflation` (CPI all items, growth rate %), `tian_trade_openness` (ADH `trade`, % of GDP), `tian_tax_revenue` (total tax revenue, % of GDP), `tian_gdp_pc` (ADH `gdp`, PPP current international USD). Mixed nominal/real and level/rate concepts, as in Tian et al.'s Table 2. NA only for private social expenditure NOR 1986–1987. Used only by the multiple-outcome variant `mo_tian`. *Update 2026-10-05:* file unchanged (byte-identical after the rebuild); `mo_tian` now runs in both arms (arm 2: with the three branches, STAN-8 donors), and the investment series are matched over the whole pre-period rather than only 1985–1988. | West Germany (DEU) + 16 ADH donors, 1985–1988 |
| `SCM_Main/Data/Prepared/trade_exposure_wdeu*.csv` (added 2026-09-26) | Built by `SCM_Main/R/16_trade_exposure.R` from TRADHIST v4. `trade_exposure_wdeu_yearly.csv`: one row per ADH-16 donor × year 1985–1989 with exports to / imports from `WDEU` (current GBP), trade sources, nominal GDP (current GBP; BEL = Belgium + Luxembourg GDP) and `trade_share_percent` = 100 × (exports + imports) / GDP. `trade_exposure_wdeu.csv`: one row per donor with mean/min/max share, `trade_exposed` (mean ≥ 10%), `borderline` (within 1 pp), ADH-16/STAN-8 flags. Exposed: BEL, NLD, AUT, CHE; borderline: DNK. *Revision 2026-09-29 (first treated year 1989, user decision):* window moved to 1984–1988, the last five pre-treatment years; mean shares BEL 23.43, NLD 21.75, AUT 19.65, CHE 14.22, DNK 9.93, NOR 8.09; exposed set and borderline unchanged. *Revision 2026-10-21 (user decision):* the `borderline` column was removed (reporting only; DNK's 9.93% stays visible in `mean_trade_share_percent`); all other columns and values are unchanged, verified against the previous file. | 16 ADH donors, 1984–1988 (1985–1989 before 2026-09-29); percent of nominal GDP |
| `Archive/Exploratory/West10_StaLa_Comparison/` | West10 state-sum comparisons, aggregate/sector investment panels, STAN feasibility and pilots | Mainly 1970–2002 |
| `Archive/Exploratory/Output/Tables/` | Root-workflow tabular results | Analysis-specific |
| `Archive/Investment Data/results_*` | Superseded/experimental investment and Bundesbank results | Historical project outputs |

*Correction 2026-11-16 (lean project; `SCM_Main/README.md` §4, "Lean project"):* `SCM_Main/Data/Prepared/` now holds the four panels `gfcf_total_logindex_1976-1978.rds`, `gfcf_total_rate.rds`, `new_assets_branch_logindex_1976-1978.rds` and `new_assets_branch_rate.rds`, plus `long_term_interest_rates_annual_1970_1988.csv` and `trade_exposure_wdeu.csv`. `vintage_rev2005/` holds the same four panels with the suffix `_rev2005`. The panels no longer carry the `panel_info` attribute; their data are identical to the earlier files. *Later on 2026-11-16:* the panels no longer carry ADH's `invest60`, `invest70` and `invest80` (never a predictor; `12_data_covariates.R` reads only gdp, trade, infrate, industry, schooling and pop); all other columns are unchanged. The following files were moved to `SCM_Main/Archive/lean_2026-11-16/Data/Prepared/`: the `_from1970` panels (both vintages; the 1970 multiple-outcome designs were removed), the unused level-scale panels `gfcf_total_index_1976-1978.rds` and `new_assets_branch_index_1976-1978.rds` (with their `_from1970` counterpart), the IMF shock files and `trade_exposure_wdeu_yearly.csv`.

Self-contained analysis folders often repeat raw inputs below their own `Data/Raw/`. Those copies exist for reproducibility; the corresponding primary `SCM_Main/Data/Raw/`, `Archive/Exploratory/Data/Raw/` or `External/` entry above remains the preferred discovery path unless the analysis README states otherwise.

## 7. Known mirrors and naming traps

- `Archive/Exploratory/Data/Raw/Sleifer/ZA8267.xls/` is **Franzmann**, not Sleifer. The copy under `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/Franzmann/` is byte-identical.
- Most `Archive/Exploratory/SCM_Analysis East Germany/Data/Raw/` files mirror the former root raw sources (now `Archive/Exploratory/Data/Raw/`). Unique additions there are Maddison Project 2023, TED growth accounting/TFP, the Heft 34 CSV extract and the Heft 33 table 2.1 transcription under `sources/`.
- The three CSVs in `Archive/COMECON Dataset/` have different download names but identical contents.
- Abadie, VGRdL, OECD SNA93, Bundesbank and Fachserie 14 files have archive or analysis-local duplicates. Prefer the primary paths listed above.
- `External/Price of War Data/` is a complete research replication tree: `data/01_raw` is source data, `data/02_processed` is constructed data, and `data/03_exports` is output. Do not treat every file as a separate source.
- Generated model objects, figures, tables and logs were inspected for classification but are not itemized as source datasets.

## 8. Maintenance rule

When adding a dataset, update this file in the same change. Record at least:

1. source/release and retrieval date;
2. variables/concepts and price basis;
3. year coverage;
4. countries, Länder or other observational units;
5. measurement units;
6. exact path and whether it is raw, mirrored or derived;
7. important comparability or licensing limitations.
