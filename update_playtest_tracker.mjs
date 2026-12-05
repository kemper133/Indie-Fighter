import fs from "node:fs/promises";
import { FileBlob, SpreadsheetFile } from "@oai/artifact-tool";

const outputPath = "outputs/playtest-tracker/indie_fighter_playtest_tracker.xlsx";
const input = await FileBlob.load(outputPath);
const workbook = await SpreadsheetFile.importXlsx(input);
const tracker = workbook.worksheets.getItem("Playtest Tracker");
const defects = workbook.worksheets.getItem("Defects");

// Keep M-02 as a passing functional test while making the design request explicit.
tracker.getRange("G18").values = [[
  "Design request, not a functional defect: assess a 16:9 presentation option that preserves sprite scale and gameplay framing."
]];

// Split the two independently reproducible M-06 failures into dedicated records.
tracker.getRange("F22:G22").values = [[
  "DEF-002, DEF-003",
  "Strike sprite scaling and Developer Mode CPU activation are independent failures; see separate defect records."
]];

defects.getRange("A5:L7").values = [
  [
    "DEF-001", "S4", "M-03", "Command list", "Any", "N/A", "Xbox",
    "Open command list", "Any fighter", "Reproduces",
    "Expected Taunt to appear with its control. Actual command list omits it. Cause confirmed: CommandListOverlay renders movement, six attack buttons, and specials only.",
    "Add a Taunt command row and adjust the overlay layout or page flow so it remains legible."
  ],
  [
    "DEF-002", "S2", "M-06", "All combat modes", "Any", "Both", "Xbox",
    "Perform any strike", "During strike animation", "Observed during test",
    "Expected a stable character scale through attacks. Actual attack cels visibly change sprite size. Likely source: runtime atlas generation uses per-cel fitting without a fixed reference scale unless the build command supplies one.",
    "Audit atlas build arguments and all runtime atlas rows. Rebuild with one character-level reference height and confirm bounded cel extents."
  ],
  [
    "DEF-003", "S2", "M-06", "Developer Test Mode", "Any", "N/A", "Xbox",
    "Press F6 to select Easy, Normal, or Hard; wait 30 seconds", "Opponent is neutral", "Confirmed in code",
    "Expected the displayed CPU mode to make the opponent approach and attack. Actual label changes but input stays neutral. Cause confirmed: CpuController.generate_input returns early unless GameState.is_exhibition(), excluding Developer Test Mode.",
    "Allow CPU input generation for GameState.is_dev_test() and add a regression test for non-static Developer Mode CPU input."
  ]
];
defects.getRange("L5").values = [[
  "Code fix applied: CommandListOverlay now displays Taunt. Automated headless suite passed; retest the player-facing layout."
]];
defects.getRange("L7").values = [[
  "Code fix applied: CPU generation now accepts Developer Test Mode; regression assertion requires an approach input. All headless suites passed. Retest in a built executable."
]];

workbook.recalculate();
const check = await workbook.inspect({
  kind: "table", range: "Defects!A4:L7", include: "values,formulas",
  tableMaxRows: 4, tableMaxCols: 12
});
console.log(check.ndjson);
const errors = await workbook.inspect({
  kind: "match", searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",
  options: { useRegex: true, maxResults: 50 }, summary: "formula errors"
});
console.log(errors.ndjson);
const preview = await workbook.render({ sheetName: "Defects", range: "A1:L10", scale: 1.2 });
await fs.writeFile("outputs/playtest-tracker/defects-review-preview.png", new Uint8Array(await preview.arrayBuffer()));
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(outputPath);
