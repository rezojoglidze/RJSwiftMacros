//
//  MockBuilderMacro+Enum.swift
//
//
//  Created by Rezo Joglidze on 28.07.24.
//

import SwiftSyntax
import SwiftSyntaxMacros

// MARK: - Mock Builder Macro Enum
extension MockBuilderMacro {
    // MARK: Methods
    static func expansionForEnum(
        enumDecl: EnumDeclSyntax,
        identifierToken: TokenSyntax, //enum name
        numberOfItems: Int?,
        context: some SwiftSyntaxMacros.MacroExpansionContext
    ) -> [SwiftSyntax.DeclSyntax] {
        
        let cases = enumDecl.memberBlock.members.compactMap {
            $0.decl.as(EnumCaseDeclSyntax.self)
        }
        
        if cases.isEmpty {
            MockBuilderDiagnostic.report(
                diagnostic: .enumWithEmptyCases,
                node: Syntax(enumDecl),
                context: context
            )
            return []
        }
        
        let mockArrayData = numberOfItems.map {
            generateMockArrayCases(
                cases: cases,
                numberOfItems: $0
            )
        }
        
        let singleMockEnumCase = generateSingleMockEnumCase(cases: cases)

        let mockCode = generateMockCodeSyntax(
            identifierToken: identifierToken,
            mockArrayData: mockArrayData,
            singleMockItemData: singleMockEnumCase
        )
        
        return [DeclSyntax(mockCode)]
    }
    
    private static func generateSingleMockEnumCase(
        cases: [EnumCaseDeclSyntax]
    ) -> ExprSyntax {
        guard let caseItem = cases.randomElement() else {
            fatalError("Cases array must not be empty")
        }
        
        return generateCaseExpression(for: caseItem)
    }
    
    private static func generateMockArrayCases(
        cases: [EnumCaseDeclSyntax],
        numberOfItems: Int
    ) -> ArrayElementListSyntax {
        var arrayElementListSyntax = ArrayElementListSyntax()
        
        let totalNumberOfCases = replicateCases(
            cases: cases,
            numberOfItems: numberOfItems
        )
        
        for caseItem in totalNumberOfCases {
            arrayElementListSyntax.append(
                ArrayElementSyntax(
                    leadingTrivia: .newline,
                    expression: generateCaseExpression(for: caseItem),
                    trailingComma: .commaToken()
                )
            )
        }
        
        return arrayElementListSyntax
    }
    
    // `.name` for a plain case, `.name(label: value, ...)` for a case with associated values
    private static func generateCaseExpression(
        for caseItem: EnumCaseDeclSyntax
    ) -> ExprSyntax {
        guard caseItem.hasAssociatedValues else {
            return ExprSyntax(
                MemberAccessExprSyntax(
                    period: .periodToken(),
                    name: .identifier(caseItem.name)
                )
            )
        }
        
        let parameters = caseItem.parameters.map {
            ParameterItem(
                identifierName: $0.0?.text,
                identifierType: $0.1,
                initialValue: nil
            )
        }
        
        return ExprSyntax(
            FunctionCallExprSyntax(
                calledExpression: MemberAccessExprSyntax(
                    period: .periodToken(),
                    name: .identifier(caseItem.name)
                ),
                leftParen: .leftParenToken(),
                arguments: getParameterListForMockElement(
                    parameters: parameters
                ),
                rightParen: .rightParenToken()
            )
        )
    }
    
    // Cycles through the cases, in declaration order, until `numberOfItems` is reached
    private static func replicateCases(
        cases: [EnumCaseDeclSyntax],
        numberOfItems: Int
    ) -> [EnumCaseDeclSyntax] {
        (0..<numberOfItems).map { cases[$0 % cases.count] }
    }
}
