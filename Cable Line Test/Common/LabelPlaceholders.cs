using System;

namespace Cable_Line_Test.Common
{
    // Values of one passed test that can go on its barcode label
    class LabelData
    {
        public string AlcCode, PartNumber, PartName, CarMaker, CarModel, Transmission, Engine, Variant;
        public string LotNo, TraceabilityCode, MachineID;
        public DateTime TestDateTime;
    }

    // The placeholders replaced in a PRN label file before printing. This one list drives both the printing
    // and the HELP > Label Print Info popup, so add new placeholders here only.
    static class LabelPlaceholders
    {
        public class Placeholder
        {
            public string Token, Description;
            public Func<LabelData, string> Value;
        }

        public static readonly Placeholder[] All =
        {
            new Placeholder { Token = "@alcCode@", Description = "ALC code scanned by the operator", Value = d => d.AlcCode },
            new Placeholder { Token = "@partNumber@", Description = "Part number", Value = d => d.PartNumber },
            new Placeholder { Token = "@partName@", Description = "Part name", Value = d => d.PartName },
            new Placeholder { Token = "@carMaker@", Description = "Car maker", Value = d => d.CarMaker },
            new Placeholder { Token = "@carModel@", Description = "Car model", Value = d => d.CarModel },
            new Placeholder { Token = "@transmission@", Description = "Transmission (AT/MT)", Value = d => d.Transmission },
            new Placeholder { Token = "@engine@", Description = "Engine", Value = d => d.Engine },
            new Placeholder { Token = "@variant@", Description = "Variant", Value = d => d.Variant },
            new Placeholder { Token = "@lotNo@", Description = "Running lot number, 7 digits (resets daily per part)", Value = d => d.LotNo },
            new Placeholder { Token = "@traceabilityCode@", Description = "yyMMdd + I + machine ID w/o first 2 chars + G1A + lot no.", Value = d => d.TraceabilityCode },
            new Placeholder { Token = "@ddMMyy@", Description = "Test date", Value = d => d.TestDateTime.ToString("ddMMyy") },
            new Placeholder { Token = "@HH:mm:ss@", Description = "Test time", Value = d => d.TestDateTime.ToString("HH:mm:ss") },
            new Placeholder { Token = "@machineID@", Description = "Machine ID", Value = d => d.MachineID },
            new Placeholder { Token = "@machineID_NoAlphabet@", Description = "Machine ID without its first 2 characters", Value = d => d.MachineID.Substring(2) },
        };

        // Only the test date goes into the traceability code, not the time
        public static string TraceabilityCode(DateTime testDateTime, string machineID, string lotNo)
        {
            return testDateTime.ToString("yyMMdd") + "I" + machineID.Substring(2) + "G1A" + lotNo;
        }

        public static string Fill(string printFileText, LabelData data)
        {
            foreach (Placeholder p in All)
                printFileText = printFileText.Replace(p.Token, p.Value(data));
            return printFileText;
        }
    }
}
