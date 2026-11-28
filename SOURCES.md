# Data sources

The data the analysis uses. All raw files sit in `SCM_Main/Data/Raw/` and
`SCM_Main/Data/External/` (not in the repository; the expected paths are
registered in `SCM_Main/R/00_setup.R`). The code only reads them; derived
panels are written to `SCM_Main/Data/Prepared/`. West10 is West Germany
without Berlin: the ten old Länder.

## 1. West Germany, earlier vintage (robustness check)

- **Source:** Arbeitskreis VGR der Länder, ESA 1995 before Revision 2005,
  WZ 93: an unpublished backcast for 1970–1990 (calculation status 2001), the
  investment edition 1991–2002 (December 2004) and the GDP edition 1991–2004
  (calculation status August 2004 / February 2005). No longer publicly
  available; provided on request by the Statistisches Landesamt
  Baden-Württemberg (StaLa BW).
- **Files** (`Data/Raw/VGRdL/StaLa BaWu/`):
  - `Investitionen/BAI_NAnl_kon.xls`, `BAI_NAnl_jew.xls`: 1970–1990,
    calculation status 2001;
  - `Investitionen/TabellenteilR1B3_BS2004.xlsx`: 1991–2002, status August 2004;
  - `BIP/BIP_BWS_jew.xls`, `BIP_jew_pro_Kopf.xls`, `BIP_kon_pro_Kopf.xls`:
    1970–1990, status 2001;
  - `BIP/TabellenteilR1B1_BS_2004.xlsx`: 1991–2004, status August 2004 /
    February 2005.
- **Used:** gross fixed capital formation (GFCF, total economy only) and new
  fixed assets (total, agriculture, producing industry, services), at current
  and 1995 prices; nominal GDP; real GDP (derived as nominal GDP × real ÷
  nominal GDP per resident, to 1990). Million EUR, by Land: West10 is the sum of the
  ten Länder to 1990 and the published West10 column from 1991.
- **Note:** the two calculation statuses meet at 1990/91 without a
  common year.

## 2. West Germany, VGRdL Revision 2005 (main analysis)

- **Source:** Arbeitskreis VGR der Länder (2007, 2010, 2011), ESA 1995
  Revision 2005, WZ 2003. `vgrdl_r3b1_bs2006.xlsx` is still available on
  [statistikportal.de](https://www.statistikportal.de/de/vgrdl/publikationen);
  the 2010 and 2011 editions have been replaced there by later ones and are
  catalogued in the Statistische Bibliothek.
- **Files** (`Data/Raw/VGRdL/Revision 2005/`): `vgrdl_r3b1_bs2006.xlsx`
  (1970–1991), `vgrdl_r1b3_bs2010_0.xlsx` (1991–2008),
  `vgrdl_r1b1_bs2010_0.xlsx` (1991–2010).
- **Used:** new fixed assets (total and the three branches) at current prices
  and as chain-linked volumes; nominal GDP; real GDP to 1988 (r3b1). Million
  EUR and volume indices. Chain-linked volumes are not additive, so West10 is chained over
  the Länder to 1991 and follows the published West10 index from 1992.
- **Note:** no West10 GFCF before 1991, so the treated series in arm 1
  is total new fixed assets (the donors report GFCF).

## 3. OECD SNA93 national accounts (arm-1 donors)

- **Source:** OECD, *1. Gross domestic product (GDP), SNA93*, archived
  dataflow `DF_SNA_TABLE1_SNA93` in the OECD Data Explorer; downloaded
  2026-08-16 (file date).
- **File:** `Data/Raw/OECD/OECD SNA93.csv`.
- **Used:** GFCF (`P51`) and GDP (`B1_GE`), at current prices (`C`) and
  constant prices of the national base year (`V`), national currency, for the
  16 donors of Abadie et al. (2015), 1970–2006.

## 4. OECD STAN (arm-2 donors)

- **Source:** OECD, *STAN Database for Structural Analysis (ISIC Rev. 3,
  SNA93)*, archived dataflow `DF_STAN08BIS`; downloaded 2026-09-17.
- **File:** `Data/Raw/OECD/OECD,DF_STAN08BIS,,filtered,2026-09-17 10-56-21.csv`.
- **Used:** GFCF at current prices (`GFCF`) and as volumes at reference year
  2000 (`GFCK`; mostly chain-linked, but additive fixed-base volumes for ESP)
  for the total (`0199`), agriculture (`0105`), producing industry (`1041` +
  `4500`, aggregated as in Horvát and Webb 2020: Laspeyres chain, Fisher chain
  for USA, plain sum for ESP) and services (`5099`); AUS, AUT, BEL, ITA, NLD,
  NOR, ESP, USA, 1976–2006.
- **Note:** Australia's series end in 2006, which ends the post-period of the
  Revision-2005 run.

## 5. Covariates of Abadie, Diamond and Hainmueller (2015)

- **Source:** replication data of Abadie et al. (2015) (Hainmueller 2014,
  Harvard Dataverse, [doi:10.7910/DVN/24714](https://doi.org/10.7910/DVN/24714)),
  in the updated version of the erratum archive (Hainmueller, February 2026).
- **File:** `Data/External/Abadie et al 2015/repgermany_updated.dta`.
- **Used:** GDP per capita (`gdp`), trade openness (`trade`), inflation
  (`infrate`), industry share (`industry`) and schooling (`schooling`) for
  West Germany and the 16 donors, pre-treatment years only. Population
  (`pop`) is in the file but not read (until 2026-11-19 it weighted the
  donor average of the balance tables).

## 6. Long-term interest rates

- **Source:** OECD Economic Outlook 119, `IRL` (long-term government bond
  rate), export of 2026-10-04, for the donors except Greece; European
  Commission AMECO, `ILN` (nominal long-term interest rates), downloaded
  2026-10-04, for West Germany (`D_W`) and Greece (from 1973).
- **Files** (`Data/Raw/Bond Yields/`):
  `OECD.ECO.MAD,DSD_EO@DF_EO,1.5,filtered,2026-10-04 15-59-02.csv`,
  `ameco0_csv/AMECO13.CSV`.
- **Used:** annual nominal rates in percent, 1970–1988; the real rate is the
  nominal rate minus ADH inflation.

## 7. CEPII TRADHIST (trade exposure of the donors)

- **Source:** CEPII TRADHIST v4 (Fouquin and Hugot 2016), downloaded
  2026-11-17 from the
  [CEPII TRADHIST page](https://www.cepii.fr/CEPII/en/bdd_modele/bdd_modele_item.asp?id=32).
  Etalab Open License 2.0.
- **File:** `Data/Raw/CEPII/TRADHIST_v4.dta` (1.1 GB).
- **Used:** bilateral merchandise trade (`FLOW`) between each donor and West
  Germany (`WDEU`) and donor GDP (`GDP_o`), current GBP, 1984–1988.
- **Note:** Belgium's trade with West Germany includes Luxembourg, so
  Belgium's GDP is taken together with Luxembourg's.

## 8. IMF Systemic Banking Crises Database (donor screen)

- **Source:** Laeven and Valencia (2026), *Systemic Banking Crises
  Database: 1970–2025*, IMF Working Paper,
  [doi:10.5089/9798229045971.001](https://doi.org/10.5089/9798229045971.001);
  data file dated 2026-09-25 (local file date).
- **File:** `Data/Raw/IMF/SYSTEMIC_BANKING_CRISES_DATABASE_2026.xlsx`,
  sheet "Crisis Resolution and Outcomes" (crisis start and end year, output
  loss).
- **Used:** a one-off screen of the donors for large shocks after 1988, cited
  in the thesis (Section 6, donor checks); the current pipeline does not read
  the file. Kept were crises that end in 1988 or later and start by the end of
  the post-period, with an output loss above 10%. Output loss is the source's
  footnote 1/: the cumulative gap between actual and HP-trend real GDP over the
  crisis start year and the three following years, in percent of trend real
  GDP. Japan (1997–2001, 45.0%) is the only donor above the threshold; the
  donor pool is not changed.
- **Note:** the source caps crisis durations at five years (marker 5/, e.g.
  Japan), so such end years are lower bounds. The screen ran in
  `SCM_Main/R/15_shock_countries.R`, which is no longer part of the pipeline
  (in git history before commit `3abad2b`).
