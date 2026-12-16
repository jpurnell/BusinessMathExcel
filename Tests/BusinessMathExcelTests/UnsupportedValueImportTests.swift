import Testing
import SwiftXLSX
@testable import BusinessMathExcel

/// The importer must report constructs it cannot represent, naming the cell and the construct.
@Suite struct UnsupportedValueImportTests {

    private func importing(_ value: CellValue) -> ModelImporter.ImportResult {
        ModelImporter.importCells([("A1", value)])
    }

    @Test func arrayConstantIsReported() {
        let result = importing(.formula(.arrayConstant([[.number(1), .number(2)]]), cached: nil))
        #expect(result.warnings.contains { $0.contains("'arrayConstant' at A1") })
    }

    @Test func immediateCallIsReported() {
        let result = importing(.formula(.call(.namedRange("f"), [.number(1)]), cached: nil))
        #expect(result.warnings.contains { $0.contains("'call' at A1") })
    }

    @Test func lambdaValueIsReportedAndAddsNoNode() {
        let result = importing(.lambda(parameters: ["x"], body: .number(1), captured: [:]))
        #expect(result.model.nodeCount == 0)
        #expect(result.warnings.contains { $0.contains("'lambda' at A1") })
    }
}
