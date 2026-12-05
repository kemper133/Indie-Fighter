import fs from "node:fs/promises";
import { Workbook, SpreadsheetFile } from "@oai/artifact-tool";

const outputDir = "outputs/playtest-tracker";
const wb = Workbook.create();
const tracker = wb.worksheets.add("Playtest Tracker");
const coverage = wb.worksheets.add("Coverage");
const supporting = wb.worksheets.add("Stages & CPU");
const defects = wb.worksheets.add("Defects");
const feedback = wb.worksheets.add("Feedback");

const statusValues = ["Not started", "In progress", "Pass", "Fail", "Blocked", "N/A"];
const statusRule = { rule: { type: "list", values: statusValues } };
const paleBlue = "#DCE6F1", navy = "#17365D", green = "#E2F0D9", red = "#FCE4D6", amber = "#FFF2CC", light = "#F7F9FC", grid = "#D9E1F2";

function title(sheet, text, lastCol) {
  const r = sheet.getRange(`A1:${lastCol}1`);
  sheet.getRange("A1").values = [[text]];
  r.merge();
  r.format = { fill: navy, font: { bold: true, color: "#FFFFFF", size: 16 }, horizontalAlignment: "left", verticalAlignment: "center" };
  r.format.rowHeight = 28;
  sheet.showGridLines = false;
}
function section(sheet, cell, text, endCol) {
  const r = sheet.getRange(`${cell}:${endCol}${cell.match(/\d+/)[0]}`);
  r.merge(); r.values = [[text]];
  r.format = { fill: paleBlue, font: { bold: true, color: navy }, verticalAlignment: "center" };
}
function styleTable(sheet, range) {
  const r = sheet.getRange(range);
  r.format.borders = { preset: "all", style: "thin", color: grid };
  r.format.verticalAlignment = "center";
}
function statusFormats(sheet, range) {
  sheet.getRange(range).conditionalFormats.add("containsText", { text: "Pass", format: { fill: green, font: { color: "#006100", bold: true } } });
  sheet.getRange(range).conditionalFormats.add("containsText", { text: "Fail", format: { fill: red, font: { color: "#9C0006", bold: true } } });
  sheet.getRange(range).conditionalFormats.add("containsText", { text: "Blocked", format: { fill: red, font: { color: "#9C0006", bold: true } } });
  sheet.getRange(range).conditionalFormats.add("containsText", { text: "In progress", format: { fill: amber, font: { color: "#9C6500" } } });
}
function setupStatus(sheet, range) { sheet.getRange(range).dataValidation = statusRule; statusFormats(sheet, range); }

title(tracker, "Indie Fighter Manual Playtest Tracker", "I");
tracker.getRange("A2:I2").format = { fill: light, font: { italic: true, color: "#44546A" } }; tracker.getRange("A2").values = [["Use the Status dropdowns to mark each item. Record a defect ID for every failure or blocker."]];
section(tracker, "A4", "Session information", "H");
const session = [["Date/time", ""], ["Tester A", ""], ["Tester B", ""], ["Windows version", ""], ["GPU/display", ""], ["Keyboard/controller", ""], ["Build version", "0.8.0"], ["Windowed/fullscreen", ""], ["Session duration", ""]];
tracker.getRange("A5:B13").values = session; styleTable(tracker, "A5:B13");
tracker.getRange("A5:A13").format = { fill: light, font: { bold: true } };
section(tracker, "D4", "Progress summary", "H");
tracker.getRange("D5:E10").values = [["Total scripts", 17], ["Passed", null], ["Failed / blocked", null], ["In progress", null], ["Not started", null], ["Release recommendation", ""]];
tracker.getRange("E6").formulas = [["=COUNTIF($D$17:$D$33,\"Pass\")"]];
tracker.getRange("E7").formulas = [["=COUNTIF($D$17:$D$33,\"Fail\")+COUNTIF($D$17:$D$33,\"Blocked\")"]];
tracker.getRange("E8").formulas = [["=COUNTIF($D$17:$D$33,\"In progress\")"]];
tracker.getRange("E9").formulas = [["=COUNTIF($D$17:$D$33,\"Not started\")"]];
styleTable(tracker, "D5:E10"); tracker.getRange("D5:D10").format = { fill: light, font: { bold: true } };
tracker.getRange("E10").dataValidation = { rule: { type: "list", values: ["Accept", "Accept with known issues", "Reject"] } };
section(tracker, "A15", "Script checklist", "I");
const scripts = [
 ["M-01", "Clean launch", "Verify normal launch has no developer-only UI or behavior."],
 ["M-02", "Options/display", "Confirm display settings work and persist."],
 ["M-03", "Command lists", "Check player-facing command lists are complete and legible."],
 ["M-04", "Mode routing", "Confirm character selection and all mode routes."],
 ["M-05", "Input mapping", "Verify keyboard, controller, and remapping behavior."],
 ["M-06", "Movement/guarding", "Check movement, collision, jump, block, and recovery."],
 ["M-07", "Ground normals", "Exercise all six ground normals for all four fighters."],
 ["M-08", "Monster armor", "Verify armor consumption, damage, and heavyweight identity."],
 ["M-09", "Luchador air offense", "Check air normals/specials, momentum, gravity, and landing."],
 ["M-10", "Nathan/Kemper presentation", "Validate Mic Check, chain art, and Nathan's taunt."],
 ["M-11", "Kemper full kit", "Test Kemper mechanics, presentation, balance, and CPU behavior."],
 ["M-12", "Paired signatures", "Run Flatliner/Chokeslam victim and facing choreography matrix."],
 ["M-13", "Stage readability", "Rate all required fighter pairings on every active stage."],
 ["M-14", "CPU difficulty", "Compare Easy, Normal, and Hard behavior in full sets."],
 ["M-15", "Match/navigation flow", "Verify intro, rounds, match-over, pause, rematch, and title routes."],
 ["M-16", "Developer mode", "Verify dev functions and confirm they do not leak into normal play."],
 ["M-17", "Stability soak", "Run repeated transitions and long-session stability checks."]
];
tracker.getRange("A16:I16").values = [["Test ID", "Script", "Objective", "Status", "Duration (min)", "Defect IDs", "Notes", "Where to record detail", "Priority"]];
tracker.getRange("A17:I33").values = scripts.map((x, i) => [...x, "Not started", "", "", "", i === 6 ? "Coverage" : i === 10 || i === 11 || i === 12 || i === 13 || i === 15 ? "Coverage / Stages & CPU" : "Notes here", ""]);
tracker.getRange("A16:I16").format = { fill: navy, font: { bold: true, color: "#FFFFFF" }, wrapText: true };
styleTable(tracker, "A16:I33"); setupStatus(tracker, "D17:D33");
tracker.getRange("E17:E33").setNumberFormat("0");
tracker.getRange("A16:I33").format.wrapText = true; tracker.getRange("A17:I33").format.rowHeight = 38;
tracker.freezePanes.freezeRows(16);
for (const [col, width] of [["A:A",10],["B:B",22],["C:C",45],["D:D",15],["E:E",14],["F:F",18],["G:G",32],["H:H",23],["I:I",12]]) tracker.getRange(col).format.columnWidth = width;

title(coverage, "Detailed Coverage Checklist", "H");
coverage.getRange("A2:H2").merge(); coverage.getRange("A2").values = [["Mark each required check separately. PASS means it was exercised and met expectations in both applicable directions/conditions."]];
coverage.getRange("A2").format = { fill: light, font: { italic: true, color: "#44546A" } };
section(coverage, "A4", "Ground normals", "H");
coverage.getRange("A5:H5").values = [["Fighter", "LP", "MP", "HP", "LK", "MK", "HK", "Both facings"]];
coverage.getRange("A6:H9").values = [["Big Monster","Not started","Not started","Not started","Not started","Not started","Not started","Not started"],["Luchador","Not started","Not started","Not started","Not started","Not started","Not started","Not started"],["Nathan Black","Not started","Not started","Not started","Not started","Not started","Not started","Not started"],["Kemper","Not started","Not started","Not started","Not started","Not started","Not started","Not started"]];
section(coverage, "A11", "Specials and character mechanics", "H");
coverage.getRange("A12:H12").values = [["Fighter / mechanic", "Signature", "Secondary", "Right-facing", "Left-facing", "Block/whiff", "Status", "Notes / defects"]];
coverage.getRange("A13:H22").values = [["Big Monster","Avalanche Lariat","Chain-Line Smash","Not started","Not started","Not started","Not started",""],["Luchador","Cometa Rana","Sol Dropkick","Not started","Not started","Not started","Not started",""],["Nathan Black","Flatliner","Mic Check","Not started","Not started","Not started","Not started",""],["Kemper","Chokeslam","Black Chain Lash","Not started","Not started","Not started","Not started",""],["Monster armor","Colossus Hammer","","","","","Not started",""],["Monster armor","Earthshaker Kick","","","","","Not started",""],["Monster armor","Avalanche Lariat","","","","","Not started",""],["Luchador","Six air normals","","","","","Not started",""],["Luchador","Two air specials","","","","","Not started",""],["Nathan","72-frame SIIIIZE taunt","","","","","Not started",""]];
section(coverage, "A24", "Kemper focused results", "H");
coverage.getRange("A25:C25").values = [["Check", "Status", "Notes / defects"]];
const kemper = ["Six normals and guard heights","Movement, durability, and pressure feel","Black Chain Lash close/mid/tip/whiff","Black Chain Lash both facings","Black Chain Lash block/interruption","Chokeslam range and startup","Chokeslam four-victim alignment","Chokeslam both facings","Chokeslam block/interruption/whiff","Corner behavior","Easy CPU Kemper","Normal CPU Kemper","Hard CPU Kemper","Complete set as Kemper","Complete set against Kemper"];
coverage.getRange("A26:C40").values = kemper.map(x => [x,"Not started",""]);
for (const r of ["A5:H9","A12:H22","A25:C40"]) styleTable(coverage, r);
for (const r of ["A5:H5","A12:H12","A25:C25"]) coverage.getRange(r).format = { fill: navy, font: { bold: true, color: "#FFFFFF" }, wrapText: true };
setupStatus(coverage,"B6:H9"); setupStatus(coverage,"D13:G22"); setupStatus(coverage,"B26:B40");
coverage.getRange("A1:H40").format.wrapText = true; coverage.freezePanes.freezeRows(5);
for (const [col, width] of [["A:A",28],["B:B",19],["C:C",19],["D:F",15],["G:G",15],["H:H",32]]) coverage.getRange(col).format.columnWidth = width;

title(supporting, "Stages, CPU, and Signature Matrix", "G");
section(supporting,"A3","Paired-signature matrix", "G");
supporting.getRange("A4:G4").values = [["Attacker / move","Big Monster victim","Luchador victim","Nathan victim","Kemper victim","Overall status","Notes / defects"]];
supporting.getRange("A5:G6").values = [["Nathan / Flatliner","Not started","Not started","Not started","Not started","Not started",""],["Kemper / Chokeslam","Not started","Not started","Not started","Not started","Not started",""]];
section(supporting,"A8","Negative cases", "G");
supporting.getRange("A9:D9").values = [["Negative case","Flatliner","Chokeslam","Notes / defects"]];
supporting.getRange("A10:D12").values = [["Blocked contact does not choreograph","Not started","Not started",""],["Startup interruption does not choreograph","Not started","Not started",""],["Whiff does not choreograph","Not started","Not started",""]];
section(supporting,"A14","Stage readability (rate 1–5; defect required below 3)", "G");
supporting.getRange("A15:G15").values = [["Stage","Monster / Luchador","Nathan / Kemper","Monster / Kemper","Luchador / Nathan","Layer/floor issues","Defect ID"]];
supporting.getRange("A16:G19").values = [["PPW Pursuit Pro Wrestling","","","","","",""],["Neon Backstreet","","","","","",""],["Azure Ruins","","","","","",""],["Sunlit Harbor","","","","","",""]];
section(supporting,"A21","CPU observations", "G");
supporting.getRange("A22:G22").values = [["Level","Set result","Reaction / guarding","Attack cadence","Jump / special use","Status","Defects"]];
supporting.getRange("A23:G25").values = [["Easy","","","","","Not started",""],["Normal","","","","","Not started",""],["Hard","","","","","Not started",""]];
section(supporting,"A27","Developer-mode coverage", "G");
supporting.getRange("A28:C28").values = [["Check","Status","Notes / defects"]];
const dev = ["Hidden from ordinary title flow","Direct -- --dev-test launch","P1 live roster switching","Opponent live roster switching","Static opponent remains neutral","Easy/Normal/Hard switching","Four-stage switching","Infinite timer","Repeated health wrapping","Non-modal command reference","Command fighter-page switching","Pause/resume interaction","Exit removes developer overlay"];
supporting.getRange("A29:C41").values = dev.map(x=>[x,"Not started",""]);
for (const r of ["A4:G6","A9:D12","A15:G19","A22:G25","A28:C41"]) styleTable(supporting,r);
for (const r of ["A4:G4","A9:D9","A15:G15","A22:G22","A28:C28"]) supporting.getRange(r).format = { fill: navy, font: { bold: true, color: "#FFFFFF" }, wrapText: true };
setupStatus(supporting,"B5:F6"); setupStatus(supporting,"B10:C12"); setupStatus(supporting,"F23:F25"); setupStatus(supporting,"B29:B41");
supporting.getRange("B16:E19").dataValidation = { rule: { type: "whole", operator: "between", formula1: 1, formula2: 5 } };
supporting.getRange("B16:E19").conditionalFormats.add("cellIs", { operator: "lessThan", formula: 3, format: { fill: red, font: { bold: true, color: "#9C0006" } } });
supporting.getRange("A1:G41").format.wrapText = true;
for (const [col,width] of [["A:A",31],["B:E",18],["F:F",16],["G:G",28]]) supporting.getRange(col).format.columnWidth = width;

title(defects,"Defect Log", "L");
defects.getRange("A2:L2").merge(); defects.getRange("A2").values = [["Add one row per defect. Link the ID back to the relevant checklist row."]]; defects.getRange("A2").format = { fill: light, font: { italic: true, color: "#44546A" } };
defects.getRange("A4:L4").values = [["Defect ID","Severity","Test ID / step","Mode / stage","P1 / opponent","Sides / facing","Input devices","Exact inputs","State / posture","Repro rate","Expected vs actual","Evidence / workaround"]];
defects.getRange("A5:L29").values = Array.from({length:25},(_,i)=>[`DEF-${String(i+1).padStart(3,"0")}`,"","","","","","","","","","",""]);
defects.getRange("A4:L4").format = { fill: navy, font: { bold: true, color: "#FFFFFF" }, wrapText: true }; styleTable(defects,"A4:L29");
defects.getRange("B5:B29").dataValidation = { rule: { type: "list", values: ["S1","S2","S3","S4"] } }; defects.getRange("B5:B29").conditionalFormats.add("containsText",{text:"S1",format:{fill:red,font:{bold:true,color:"#9C0006"}}}); defects.getRange("B5:B29").conditionalFormats.add("containsText",{text:"S2",format:{fill:amber,font:{bold:true,color:"#9C6500"}}});
defects.freezePanes.freezeRows(4); defects.getRange("A1:L29").format.wrapText = true;
for (const [col,width] of [["A:A",12],["B:B",10],["C:C",16],["D:F",18],["G:G",16],["H:H",24],["I:I",18],["J:J",12],["K:K",38],["L:L",32]]) defects.getRange(col).format.columnWidth=width;

title(feedback,"Subjective Evaluation", "C");
feedback.getRange("A2:C2").merge(); feedback.getRange("A2").values = [["Score each area 1–5 and add a short reason. Use the final recommendation on the main tracker."]]; feedback.getRange("A2").format = { fill: light, font: { italic: true, color: "#44546A" } };
feedback.getRange("A4:C4").values = [["Question","Score (1–5)","Reason"]];
const questions = ["Combat readability","Input responsiveness","Big Monster power/clarity","Luchador mobility/clarity","Nathan identity/clarity","Kemper identity/clarity","Flatliner presentation","Chokeslam presentation","CPU enjoyment","Stage readability","Menu and HUD readability","Overall fun"];
feedback.getRange("A5:C16").values = questions.map(x=>[x,"",""]); feedback.getRange("A18:B21").values = [["Best-feeling fighter and why",""],["Worst-feeling fighter and why",""],["Clearest stage and why",""],["Least-clear stage and why",""]];
feedback.getRange("A23:C23").merge(); feedback.getRange("A23").values=[["Three highest-priority improvements"]]; feedback.getRange("A24:B26").values=[["1",""],["2",""],["3",""]];
feedback.getRange("A4:C4").format={fill:navy,font:{bold:true,color:"#FFFFFF"}}; styleTable(feedback,"A4:C16"); styleTable(feedback,"A18:B21"); styleTable(feedback,"A24:B26");
feedback.getRange("B5:B16").dataValidation={rule:{type:"whole",operator:"between",formula1:1,formula2:5}}; feedback.getRange("B5:B16").conditionalFormats.add("colorScale",{colors:[red,amber,green],thresholds:["min",{type:"percentile",value:50},"max"]});
feedback.getRange("A1:C26").format.wrapText=true; feedback.getRange("A:A").format.columnWidth=34; feedback.getRange("B:B").format.columnWidth=14; feedback.getRange("C:C").format.columnWidth=48;

wb.recalculate();
await fs.mkdir(outputDir,{recursive:true});
const output=await SpreadsheetFile.exportXlsx(wb); await output.save(`${outputDir}/indie_fighter_playtest_tracker.xlsx`);

const check=await wb.inspect({kind:"table",range:"Playtest Tracker!A15:I33",include:"values,formulas",tableMaxRows:20,tableMaxCols:9}); console.log(check.ndjson);
const errors=await wb.inspect({kind:"match",searchTerm:"#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",options:{useRegex:true,maxResults:50},summary:"formula errors"}); console.log(errors.ndjson);
for (const [sheetName, range, fileName] of [["Playtest Tracker","A1:I33","preview.png"],["Coverage","A1:H40","coverage-preview.png"],["Stages & CPU","A1:G41","stages-preview.png"],["Defects","A1:L29","defects-preview.png"],["Feedback","A1:C26","feedback-preview.png"]]) {
  const preview=await wb.render({sheetName,range,scale:1.1});
  await fs.writeFile(`${outputDir}/${fileName}`,new Uint8Array(await preview.arrayBuffer()));
}
