# BusinessMathExcel Master Plan

**Purpose:** Source of truth for project vision, architecture, and goals.

---

## Project Overview

### Mission
Provide a bidirectional translation layer between BusinessMath computational models
and Excel workbooks with live, interactive formulas. Models are constructed as
computational graphs (DAGs) that export to .xlsx with cell-referenced formulas,
and import back from .xlsx into graph form.

As of **0.7.0** the import direction goes further than transcription: a workbook written by
somebody else can be *recognized* — its accounts, timeline, period rules and carried balances
recovered — and then run as a `ModelDefinition` or emitted as Swift source. Measured on the
Wharton LBO Practice Model: 85% of cells recognized, 46 accounts, and 125 of 125 values matching
the sheet's own.

### Target Users
- **BusinessMath consumers** who need Excel output for financial models, reports, and analysis
- **Swift developers** who need to generate Excel files with live formulas from any Swift application
- **MCP server operators** who want to return downloadable Excel workbooks from tool calls

### Key Differentiators
- **Computational graph architecture** — models are DAGs of NodeRef/NodeFormula, cell positions assigned at export
- **Live Excel formulas** — exported workbooks recalculate when inputs change (PMT, NPV, IRR, SUM, etc.)
- **Bidirectional** — import .xlsx back into graph form, categorize formulas by type
- **Pure Swift, Foundation only** — no external dependencies beyond BusinessMath + SwiftXLSX
- **Open XML compliant** — produces files that open in Excel, Numbers, Google Sheets, LibreOffice

---

## Architecture

### The Pipeline

```
Export: ExcelModel (DAG) -> LayoutStrategy -> ModelExporter -> SwiftXLSX Workbook -> .xlsx
Import: .xlsx -> SwiftXLSX Workbook -> ModelImporter -> ExcelModel (DAG) -> FormulaMapper -> BusinessMath
```

### Core Types

| Type | Responsibility |
|------|---------------|
| `NodeRef` | UUID-based stable node identity, decoupled from cell positions |
| `NodeFormula` | Recursive enum referencing NodeRefs; resolves to FormulaAST at export |
| `ExcelModel` | DAG container with sections, node lookup, table registration |
| `LayoutStrategy` | Protocol for pluggable cell positioning (labels, values, sections) |
| `VerticalLayoutStrategy` | Default layout: 2-col gutter, labels in C, values in D, opt-in table awareness |
| `CompactLayoutStrategy` | Vertical layout, no separators between sections, table-aware |
| `HorizontalLayoutStrategy` | Sections side-by-side, table-aware grid rendering |
| `DashboardLayoutStrategy` | N-column grid of sections with band wrapping, table-aware |
| `SheetGroup` | Named group of sections that share a worksheet |
| `MultiSheetLayoutStrategy` | Each section on its own worksheet or grouped via SheetGroup, configurable per-sheet layout |
| `SheetCell` | Sheet-qualified cell reference for cross-sheet formula resolution |
| `MultiSheetAssignment` | Per-sheet CellAssignment collection with global node mapping |
| `ModelExporter` | Converts ExcelModel to single-sheet SwiftXLSX Workbook with resolved formulas |
| `MultiSheetExporter` | Converts ExcelModel to multi-sheet Workbook with cross-sheet formula resolution |
| `ModelImporter` | Converts SwiftXLSX Workbook cells into ExcelModel graph, single-sheet or all sheets; reports every construct it cannot translate |
| `FormulaMapper` | Categorizes imported formulas into financial/statistical groups |

### Builders (auto-construct models from BusinessMath types)

| Builder | Input | Output |
|---------|-------|--------|
| `AmortizationModelBuilder` | Principal, rate, term | ExcelModel with PMT/IPMT/PPMT table |
| `DCFModelBuilder` | Discount rate, cash flows | ExcelModel with NPV/IRR formulas |

### Extensions

| Extension | Purpose |
|-----------|---------|
| `MonteCarloExtension` | N-iteration simulation with Distribution types, adds Data + Summary sheets |

### Legacy Translators (deprecated)

| Translator | Replacement |
|------------|-------------|
| `AmortizationTranslator` | `AmortizationModelBuilder` + `ModelExporter` |
| `SensitivityTranslator` | `ExcelModel` + `ModelExporter` |
| `SimulationTranslator` | `MonteCarloExtension` + `ModelExporter` |
| `TornadoTranslator` | `ExcelModel` + `ModelExporter` |

---

## Technology Stack

| Component | Technology |
|-----------|-----------|
| Language | Swift 6.2 (strict concurrency) |
| Platform | macOS 14+, iOS 17+ |
| Dependencies | BusinessMath 3.0.0-alpha.22, SwiftXLSX 0.37.3, SwiftExcelFunctions 1.0.0-alpha.6 — each `.upToNextMinor(from:)`; see `CLAUDE.md`, "Why the pins are loose" |
| Testing | Swift Testing, 576 tests across 51 suites (XCTest until 2026-10-06) |

### Module Status

- [x] BusinessMathExcel — 576 tests

### Project Structure

```
BusinessMathExcel/
├── Package.swift
├── CLAUDE.md
├── CHANGELOG.md
├── .claude/
├── Sources/BusinessMathExcel/
│   ├── Model/
│   │   ├── NodeRef.swift
│   │   ├── NodeFormula.swift
│   │   ├── ExcelModel.swift
│   │   └── ResolutionError.swift
│   ├── Export/
│   │   ├── LayoutStrategy.swift
│   │   ├── VerticalLayoutStrategy.swift
│   │   ├── CompactLayoutStrategy.swift
│   │   ├── HorizontalLayoutStrategy.swift
│   │   ├── DashboardLayoutStrategy.swift
│   │   ├── ModelExporter.swift
│   │   ├── MultiSheetAssignment.swift
│   │   ├── MultiSheetLayoutStrategy.swift
│   │   └── MultiSheetExporter.swift
│   ├── Builders/
│   │   ├── AmortizationModelBuilder.swift
│   │   └── DCFModelBuilder.swift
│   ├── Import/
│   │   ├── ModelImporter.swift
│   │   └── FormulaMapper.swift
│   ├── Extensions/
│   │   ├── Distribution.swift
│   │   └── MonteCarloExtension.swift
│   ├── BusinessMathExcel.docc/
│   │   └── BusinessMathExcel.md          (landing page)
│   ├── AmortizationTranslator.swift      (deprecated)
│   ├── SensitivityTranslator.swift       (deprecated)
│   ├── SimulationTranslator.swift        (deprecated)
│   └── TornadoTranslator.swift           (deprecated)
├── Tests/BusinessMathExcelTests/
│   └── (54 test files, 576 tests)
└── development-guidelines/               (gitignored)
```

---

## Completed Phases

### v0.1.0 — Legacy Translators
- [x] AmortizationTranslator, SensitivityTranslator, SimulationTranslator, TornadoTranslator
- [x] Pre-computed values written to Excel (no live formulas)

### v0.2.0 — Package Modernization
- [x] Swift 6.2, local SwiftXLSX dependency, live formula strings

### v0.3.0 — Computational Graph Architecture
- [x] Phase 1: Core types (NodeRef, NodeFormula, ExcelModel, ResolutionError)
- [x] Phase 2: Export pipeline (LayoutStrategy, VerticalLayoutStrategy, ModelExporter)
- [x] Phase 3: Builders (AmortizationModelBuilder, DCFModelBuilder)
- [x] Phase 4: Import pipeline (ModelImporter, FormulaMapper)
- [x] Phase 5: Monte Carlo extension (Distribution, MonteCarloExtension)
- [x] Phase 6: Legacy deprecation (all 4 translators deprecated)

### v0.4.0 — Custom Layout Strategies
- [x] HorizontalLayoutStrategy: sections side-by-side
- [x] DashboardLayoutStrategy: N-column grid with band wrapping
- [x] Table-aware rendering: CellAssignment.tableColumnHeaders, ExcelModel.allTables
- [x] ModelExporter table header writing

### v0.5.0 — Compact and Multi-Sheet Layout
- [x] CompactLayoutStrategy: vertical, no separators, table-aware
- [x] MultiSheetLayoutStrategy: each section on its own worksheet
- [x] MultiSheetExporter: multi-sheet export with cross-sheet formula resolution
- [x] SheetCell + MultiSheetAssignment: cross-sheet data types


### Unreleased — Dependency Pin and a Zero-Warning Gate
- [x] BusinessMath 2.2.1 pin repaired after the upstream tag moved; SwiftPM's fingerprint
      record was the actual blocker, not `Package.resolved`
- [x] `.quality-gate.yml` reduced to keys the schema defines — `checkers:`/`exclude:` were
      fiction the decoder discarded, so the file never described what ran
- [x] DocC catalogue added; `doc-lint` and `doc-code` now have something to examine
- [x] 121 test force unwraps replaced with `try XCTUnwrap`; zero force unwraps in the repo
- [x] Full gate green: 40 of 45 checkers, 0 errors, 0 warnings, no overrides

### 0.10.0 — Swift Testing, and a gate that can see the assertions
- [x] Test suite migrated from XCTest to Swift Testing: 50 suites, 572 tests carried over by
      name, none lost; 573 with the one added. Same six corpus tests skip, now by `.enabled(if:)`
- [x] 84 presence-only assertions (`XCTAssertNotNil`) replaced with unwraps and exact values.
      They had always been weak; the gate's rule could not read the XCTest spelling of them
- [x] `TypedSourceWriter` reads a period's year and month from `Period`, not from a calendar of
      its own
- [x] `MonteCarloExtension` derives percentile labels and fractions from integer percents
- [x] Test dates built from one fixed calendar, at noon UTC; suite passes under three time zones
- [x] Full gate green: 46 of 46 checkers, 0 errors, 0 warnings, no overrides

### 0.10.0 — Telemetry reaches the corpus again
- [x] `consistency.corpusPath` is a literal relative path. It had been `${ORG_JUDGEMENT_CORPUS:-}`
      since the 2026-09-12 remediation; the gate never expanded it, wrote 130 telemetry files
      into a directory of that name here, and `consistency` passed by skipping
- [x] Stranded telemetry moved out of the repository into a holding directory in the corpus
- [x] `consistency` runs for real: 1.00 against 0.70, no findings. Gate 46 of 46, 0/0

### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 0
- [x] BusinessMath pin bumped 2.2.1 → 2.7.0, which is where `ModelDefinition`, `Period`,
      `PeriodType`, and the cycle solvers live — 2.2.1 had no `Model Definition/` at all
- [x] No `BusinessMathDSL` reference existed in this repo, so that half of the phase was
      already satisfied
- [x] No source changes were needed; 293 tests pass unchanged across the bump

### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 1
- [x] `ModelImporter.convertAST` reports every formula node it drops; it previously took no
      warnings parameter at all, so a workbook could import substantially lossy in silence
- [x] `.cellRange` translates to `NodeFormula.range` — `SUM(D5:D16)`, `NPV(rate, D5:D16)`,
      `IRR(D4:D16)` are what real financial workbooks are made of
- [x] `NodeFormula.power` added; `(1+r)^n` round-trips as `^` and is evaluated directly rather
      than through `MonteCarloExtension`'s `case .function: return 0`
- [x] Array-formula cells named as such rather than lumped in with `.date`/`.error` — they are
      the detection signal for sensitivity-table recognition in Phase 6
- [x] `ModelImporter.importAllSheets(_:)` imports every worksheet; labels are sheet-qualified
      and `ImportResult.sheetCellToNode` keeps colliding cell references apart

### Unreleased — SwiftXLSX 0.7.0 and the shared-formula correction
- [x] SwiftXLSX bumped 0.6.0 → 0.7.0: shared formulas and What-If data tables were being read as
      their cached constants, so 81 of 155 formula cells on the Wharton `ANSWER KEY` were invisible
- [x] Corrected import fidelity on that sheet: **155 formula cells, 139 clean, 16 degraded,
      12 warnings** — the earlier "65 of 74" measured less than half the formulas
- [x] Phase 6's detection signal corrected in the proposal: data tables are `<f t="dataTable">`
      elements naming their span and drivers, not `.array` cells. Neither reference workbook has
      a single `.array` cell

### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 2 (complete)
- [x] Comparison operators in `NodeFormula`, pulled forward from D8; `IF` needed nothing,
      being a function rather than an AST node
- [x] `Coverage` and `Diagnostic` — the vocabulary the stages report through
- [x] `SheetGrid`: topology and axis detection, with the rule and its exclusions documented
- [x] `PeriodAxis`: headings to BusinessMath `Period` values; annual only, chosen from the files
- [x] `LabeledSeries`: binding anchored on the axis rather than on adjacency
- [x] `FormulaUniformity`: R1C1 shape comparison honouring `$`, plus a `seededRollforward`
      classification so the commonest expressible structure is not counted as a hand edit
- [x] **Measured on the Wharton `ANSWER KEY`: 6 annual periods, 279 populated cells, 196
      recognized (70%), 36 series bound — 26 uniform, 3 seeded rollforward, 7 non-uniform.**
      Six of the seven are the assumptions-block artifact, leaving one genuine irregularity.
      Coverage is reported, never asserted

### Superseded — Excel→ModelDefinition Recognizer, Phase 2 (scope, as planned)
- [ ] Stages 1–2: `SheetGrid`, `PeriodAxis`, `LabeledSeries`, with address-fallback naming
- [ ] `Coverage` instrumented, plus per-row formula-uniformity reporting
- [ ] `IF` and the comparison operators in `NodeFormula` — **pulled forward** from decision D8,
      which had placed them behind the upstream function-registry gate. They are operators rather
      than registry entries, so they need nothing upstream, and a production credit model measured
      2982 `IF`s across 5011 formulas where Wharton shows one. Representation only: D9 still
      governs what an `IF` *means*, and a timeline-answerable `IF` is still demoted to data.
      See `project/plans/proposals/PROPOSAL_excel_to_model_recognizer.md` §15 Q0.
### 0.7.0 — Excel→ModelDefinition Recognizer, Phases 3 and 4 (complete)
- [x] `LagDecomposition`: a period-local formula plus the carries it implies, with `$` read as
      the seam between "fills across" and "pinned"
- [x] `RecognizedModel` / `ExcelRecognizer`: recognition never throws and produces a plan;
      anything it cannot express becomes residue with a reason
- [x] `ModelMaterializer` (the proposal's `ModelBuilder`; that name is taken in core) — the
      opposite discipline: it validates and throws, because a definition with a hole in it
      would run and produce numbers
- [x] **Golden path: the validation trace reproduces Excel's own 1,000,000 / 1,150,000 /
      1,322,500.** A row growing off its own prior value prints its *openings*, so the row's
      label stays on the carried series and the derived account takes a `Closing` suffix.
      Naming them the other way round is self-consistent and reports every figure one period
      early — which is what this test exists to catch, and did
- [x] **Circular sweep: year-one interest 11.75** on a cash-swept revolver — 120 opening, 115
      closing, 117.5 average, 10%. Beginning-balance accrual gives 12.00, so that one number
      separates a correct cyclic solve from a model that broke the circle by timing. The cycle
      is found by `dependencyReport()` and converged by `PeriodDriver`
- [x] Carries seed from the defining row's **own** first period, not from the referenced cell.
      For a self-carry the two agree; for `D4 = C7` they do not, and the referenced cell is a
      formula with no prior period to compute from
- [x] `unseededCarry`: an opening the sheet does not state is refused, not defaulted to zero.
      The zero produced a model that ran, converged, and was wrong in every period
- [x] **Measured 2026-09-02 on the Wharton `ANSWER KEY`: 21 accounts, 3 rollforwards, 12
      residue; recognition coverage unchanged at 70%.** Phases 3 and 4 made recognized cells
      *runnable* rather than recognizing more of them. The sheet does not yet materialize, for
      one identifiable reason: rows 3–11 are two side-by-side assumption tables whose value
      column H is also the 2026 period column, so `Revenue growth` reads as `10%` in D11 and
      `SUM(H9:H10)` in H11 and is refused. This makes **block detection** Phase 5's first item,
      ahead of `UnitInference`

### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 5a: block detection (complete)
- [x] **Rule 1** — a label owns a value only when no other text cell stands between them. Real
      models put small tables side by side and their value columns land wherever the page was
      laid out, including in the timeline's columns
- [x] **Rule 2** — the axis governs the rows at or below its heading line. Outside that block the
      anchor column carries no at-close meaning, and a label with one value is a **scalar**:
      a literal holds for every period, a formula stays derived
- [x] `ScalarBlock`, `DataTableBlock`; `ambiguousAssumption` and `unresolvedReference` diagnostics
- [x] `SUM` over a cell range — readable because it stays in one column, not because the column
      is a period. A range running *along* the timeline is refused with a reason
- [x] Named ranges, via **SwiftXLSX 0.8.0** — `Circ` was unresolvable, not unsupported: the
      reader parsed `xl/workbook.xml` for defined names and discarded the result twice
- [x] A What-If table speaks for its own cells. Excel declares the span on the master cell; a
      two-way table also occupies the input row above and column left
- [x] A text literal is not an account. `IF(L11=H11,"True",…)` rendered `True` as a bare name,
      which reads as a reference and would bind to a real account spelled that way
- [x] **A reference takes the name the binder gave the cell**, not one re-derived from the
      nearest label. `Equity of PE Firm` resolved row 58's `Debt` to the `Debt` *assumption* in
      row 4 and computed 60% in every period against a sheet saying 0 and then 240.98
- [x] `ModelMaterializer.buildResolvable(from:)` — builds what resolves and returns what it
      dropped. Refusal, not repair
- [x] **Measured 2026-09-02: the `ANSWER KEY` materializes and runs. 125 of 125 values match
      what Excel cached, to 1e-4 relative.** Recognition coverage 72% (202 of 279), 46 accounts,
      residue 3, non-uniform rows 1, `unsupportedFormulaNode` 0
- [x] One account left out and named: `Equity of PE Firm` needs row 58, which holds literals
      until the final year and then a formula — a *terminal event* rather than a period series,
      which a one-rule-per-account model cannot state. IRR 24.67% and MoM 3.01 still reproduce
### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 5b: unit inference (complete)
- [x] Formats carried through `ModelImporter` and `SheetGrid`, never interpreted there. Needs
      **SwiftXLSX 0.9.0** (`Worksheet.style(at:)`) — styles were resolved on read from the start
      and kept where no caller could reach them
- [x] `UnitInference`: format establishes the dimension, label may sharpen it, neither invents
      one. A proportion is a `ratio` unless the label says per period, because calling a rate a
      ratio is imprecise but true and calling a margin a rate is false
- [x] `_` is a width placeholder, not a character: `#,##0_)_%` displays no percentage. 39 cells
      would have read as rows contradicting themselves and 7 more as proportions
- [x] The at-close cell is evidence — sometimes a row's only cell formatted as money
- [x] `unitInferenceFailed` at **info**, `unitConflict` at warning
- [x] **Measured 2026-09-02: 30 of 46 accounts carry a unit (18 money, 5 rate, 7 ratio), 0
      conflicts, all 17 of the sheet's formats read correctly.** 16 state nothing, which is
      honest: 148 of 279 cells are `General`. The 125-of-125 agreement is unchanged
### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 5c: `TypedSourceWriter` (complete)
- [x] `RecognizedExpression` — the recognizer carries its formula tree and renders the string
      from it. A rendered formula is lossy and `FormulaEvaluator.Node` is internal upstream, so
      writing a parser for our own output would have been the fourth instance this session of
      recovering by inference something known for certain a moment earlier
- [x] `TypedSourceWriter` — emits an `enum` of static members, not top-level code, so the output
      compiles into a library or test target rather than only as `main.swift`
- [x] Typed only when every account read has a known unit, every operation has an overload
      upstream, and the result's unit matches. Otherwise the string API, which makes no claim
- [x] **The emitted source compiles**, proven by a golden file the test target builds — a
      subprocess is refused by the safety checker and `ProcessRunner` is not importable here. A
      regeneration test stops the golden drifting from what the writer emits
- [x] The generated model agrees with materializing the plan, compared account by account against
      the other route rather than against constants
- [x] **Measured 2026-09-03: 167 lines, 33 typed line items, 10 of 30 definitions checked by the
      build.** Nothing refused by the algebra — 13 untyped accounts state no unit, 6 are `SUM` or
      `AVERAGE` with no typed overload upstream, 1 reads a unitless account. 125-of-125 unmoved
- [x] `factor(_:)` for the growth idiom, found by measuring: `Revenue * (1 + [% growth])` is
      `Money × (Ratio + Rate)`, which has no overload — and that refusal is exactly why
      `factor(_:)` exists upstream
### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 6: What-If tables (complete)
- [x] `RecognizedSensitivity` — a two-variable table read, not merely located. Everything that
      gives one meaning sits around the body and is identified by position: driver values above
      and to the left, the measured formula in the corner
- [x] Orientation pinned by an asymmetric fixture, where a transposed reading fails rather than
      passing by symmetry, and again on the real 5×5 grid
- [x] Mapped to BusinessMath's `TwoWayScenarioSensitivityAnalysis`, keeping the index order that
      type documents
- [x] `RecognizedModel.sensitivities` — beside the accounts, not among them. A grid of answers is
      not a rule, and `ModelMaterializer` ignores it
- [x] Needed **SwiftXLSX 0.10.0** (`write(_:to:cached:style:)`), released for it — a data table's
      body is cached numbers under one marker, and no workbook built in code could look like that
- [x] **Measured 2026-09-03: coverage 72% → 85%** (202 → 238 of 279), the table's 36 cells
      exactly. 125-of-125 agreement unmoved
- [x] **The gate's *recomputed* grid is not met and cannot be.** The measured output is
      `IRR(D61:I61)` — an aggregate over the timeline, which a period-local model does not compute
      — reducing `Equity of PE Firm`, the row Phase 5a recorded as beyond one rule per account.
      Recorded in §20.2 and §20.6 rather than worked around






### 0.7.0 — Excel→ModelDefinition Recognizer, Phase 8: a model spans sheets (complete)
- [x] Accounts carry their sheet; a workbook is recognized as one model, with names qualified
      only where they would otherwise mean two things
- [x] Cross-sheet references resolve in two passes — names settled everywhere before any formula
      is translated, because a translation reads those answers and cannot be revised later
- [x] Exposed and fixed a `FormulaUniformity` defect: a cross-sheet reference canonicalised
      absolutely, so every row holding one was refused as disagreeing with itself
- [x] Needed **SwiftXLSX 0.11.0** (scoped dependency graph) and **0.11.1** (a `$` marker is not a
      different cell), both released for it
- [x] **A corpus, so generality is measured rather than assumed** — 77 workbooks nobody wrote for
      us, read from configured paths, never committed
- [x] **Measured 2026-09-04:** 60 of 77 corpus workbooks, 12 of 18 credit-model sheets and most of
      one 104-sheet media model have no timeline the recognizer can find, while a dependency graph
      builds on all of them. Proposal §21.4: the last phase buildable on the old ordering

### Unreleased — Excel→ModelDefinition Recognizer, Phase 9: the axis is a finding (complete)
- [x] `ShapeRun` — maximal runs of adjacent cells sharing one R1C1 shape, across rows and down
      columns. A rule filled across a row is the same formula in every column, which is a fact
      about the formulas rather than the labels above them
- [x] `ShapeRun.consensus(among:)` — the span the most runs agree on, carrying the agreeing count
      as its evidence. Nothing derived below three agreeing runs, and nothing derived on a tie
- [x] `SheetGrid.AxisProvenance` — an axis is read from headings or derived from shape runs, and
      which one answered is recorded, because the periods differ in kind
- [x] **A derived axis carries ordinal periods, not names.** The structure of a model is
      mechanical; its labels are arbitrary. Counted from one, because `Period.year(0)` does not
      survive Foundation's Gregorian era boundary and returns equal to `Period.year(1)`
- [x] `DiagnosticCode.derivedAxisDiffers` — the header axis is kept and the difference reported.
      Narrowed to *reaches outside the heading span* after the first rule fired on Wharton, where
      the exit year is simply computed its own way
- [x] **Measured 2026-09-04, before and after, both run:** workbooks with a timeline 19 → **56 of
      79**; sheets with an axis 67 → **297 of 674**; accounts recovered **839 → 4,894**. Wharton
      unmoved at 85% coverage and 125-of-125. The disagreement rule names exactly the 12 credit
      sheets §21.4 had identified by a different route
- [x] **And found the ceiling.** The media model gained 61 timelines and 6 accounts, so the axis
      was never what stood in its way; 377 of 674 sheets still return zero. Proposal §22.6, §22.7

---

### 0.10.0 — Current BusinessMath and SwiftExcel family
- [x] BusinessMath 3.0.0-alpha.22, SwiftXLSX 0.37.3, SwiftExcelFunctions 1.0.0-alpha.6
- [x] Breaking: `AmortizationModelBuilder.build(from:)` throws
- [x] Importer and recognizer report the new formula and value kinds as unsupported

## Future Work

### The reorientation — proposal §23

Recognition is an *interpreter*: it asks whether a sheet is a financial model with a timeline and
accounts, and returns nothing when the answer is no. The goal is a **translator** — take an
arbitrary spreadsheet, model the relationships between its cells as a graph, hold that graph as
the intermediate structure, and re-emit both a working spreadsheet and Swift that can be enhanced
or used elsewhere. Decoration (labels, colours, headings) is a separate concern for later.

The substrate exists: SwiftXLSX's `DependencyGraph` answers every structural question the goal
needs and builds on all 674 corpus sheets, against recognition's 297. Most of the recognizer is
reused, reordered — `ShapeRun` becomes graph compression rather than a precondition, and
recognition becomes an optional enrichment pass over a graph that already exists.

It also makes a gate possible that cannot be fitted to a corpus: **read any workbook → graph →
re-emit → the formulas evaluate to what the original evaluated to.** Checkable on files nobody has
seen. See §23.7 for the four questions still open.

### Named by measurement, not speculation

Each of these was found by running the recognizer against a real workbook, and each is recorded
where it was found rather than guessed at here.

- **A summary-metrics layer.** `IRR`, `NPV` and `MoM` are aggregates over a whole timeline, and a
  `ModelDefinition` is period-local by design. That is why Phase 6 cannot recompute a sensitivity
  grid, and why `MOM` and `IRR` on the Wharton sheet are among the cells still uncounted. See
  proposal §20.7.
- **Terminal-event rows.** A row holding literals until its final period and then a formula —
  `Equity of PE Firm` depends on one — cannot be stated by a model with one rule per account. It
  is the single account the Wharton sheet still drops.
- **A typed `sum` upstream.** BusinessMath's typed layer has `min`, `max` and `abs`; six of the
  twenty untyped definitions in emitted source are `SUM` or `AVERAGE`. A total is most of what a
  financial model is made of.
- **Rows below the axis, off the period columns.** The same shape Rule 2 fixed above the axis.

### Earlier candidates

- SensitivityModelBuilder — varies one input across a range, records output
- TornadoModelBuilder — ranked sensitivity analysis with live formulas
- Cross-sheet formula references in MonteCarloExtension
- Additional Distribution types (beta, Poisson)
- Summary sheet generation — auto-generated sheet referencing key outputs from other sheets

---

## References

| Resource | Location |
|----------|----------|
| SwiftXLSX source | `../../../SwiftXLSX/` — i.e. `Development/Swift/SwiftXLSX`, not a sibling of this repo (local working copy; the build resolves the pinned tag) |
| BusinessMath source | `../BusinessMath/` (local working copy; the build resolves the pinned tag) |
| CHANGELOG | `./CHANGELOG.md` |

---

**Last Updated:** 2026-12-16 — reconciled for the **0.10.0** release: test counts refreshed (576), the missing 0.9.0 CHANGELOG section added from the tag message. Earlier the same day: dependencies moved to BusinessMath 3.0.0-alpha.22, SwiftXLSX 0.37.3 and SwiftExcelFunctions 1.0.0-alpha.6.

**Previously:** 2026-10-06 — `corpusPath` repaired and noted under Current Status (telemetry had not reached the corpus since 2026-09-12; see CHANGELOG). Earlier the same day: reconciled after the Swift Testing migration; not a release. The Technology Stack table's Testing row said "XCTest, 293 tests across 24 files" and its Dependencies row still named SwiftXLSX 0.2.0 and BusinessMath 2.2.1 pinned `exact:` — both rows were several releases stale and are corrected to what `Package.swift` and the suite now say (573 tests, 50 suites, 46/46 checkers, 0/0). An "Unreleased" block was added to Current Status for the migration. Not reconciled, and recorded so it is not mistaken for done: the `v0.9.0` tag exists and `CHANGELOG.md` has no 0.9.0 section — its newest release heading is 0.8.0 — and the Module Status line below the stack table still reads "138 public APIs … 293 tests". Neither was touched here because neither could be verified from this change.

**Previously:** 2026-09-10 — reconciled for the **0.8.0** release. Counts refreshed to 572 tests, 45/45 checkers, 0/0. `SimulationInputs` shipped, and with it the SwiftExcelFunctions dependency this repo had deliberately trailed: a Risk Solver workbook's own formulas now say which cells are uncertain and which are reported, which is a question recognition cannot answer from structure alone. Recorded against it, because a plan that hides where it was wrong is worth less than one that shows it: **this release ships a scheduled build failure.** BusinessMath is pinned `exact: "2.15.0"` here while SwiftExcelFunctions' `main` requires `.upToNextMinor(from: "3.0.0-alpha.3")`; 0.8.0 resolves only because it pins SwiftExcelFunctions v0.7.1, whose manifest still asks for `from: "2.11.0"`. The break lands at the next upstream bump. It is the first item in the handoff and is documented in `CLAUDE.md`.
