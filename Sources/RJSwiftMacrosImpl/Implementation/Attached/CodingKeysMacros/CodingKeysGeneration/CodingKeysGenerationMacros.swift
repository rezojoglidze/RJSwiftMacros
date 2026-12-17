//
//  CodingKeysGenerationMacros.swift
//
//
//  Created by Rezo Joglidze on 14.07.24.
//

import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftDiagnostics
import RJSwiftMacrosShared

// MARK: - Coding Keys Macro
public struct CodingKeysMacro: MemberMacro {
    // MARK: Methods
    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        let cases: [String] = try declaration.memberBlock.members.compactMap { member in
            guard let variableDecl = member.decl.as(VariableDeclSyntax.self),
                  hasSupportedType(variableDecl),
                  let property = variableDecl.variableName else { return nil }
            
            // An explicit `@CodingKeyProperty` takes precedence over every other rule below.
            if let element = attributesElement(withIdentifier: Constants.codingKeyPropertyIdentifier.rawValue, in: variableDecl.attributes) {
                guard let customKeyName = customKey(in: element) else {
                    let diagnostic = Diagnostic(node: Syntax(node), message: CodingKeysDiagnostic())
                    throw DiagnosticsError(diagnostics: [diagnostic])
                }
                return "case \(property) = \(customKeyName)"
            }
            
            guard isIncludedInCodingKeys(variableDecl) else { return nil }
            
            switch getCodingKeyType(from: node) {
            case .camelCase:
                return "case \(property)"
            case .snakeCase:
                return "case \(property) = \"\(property.dropBackticks().snakeCased())\""
            }
        }
        guard !cases.isEmpty else { return [] }
        
        let casesDecl: DeclSyntax = """
enum CodingKeys: String, CodingKey {
    \(raw: cases.joined(separator: "\n    "))
}
"""
        return [casesDecl]
    }
    
    /// Only simple (`Int`, `String`, ...) and array types, optional or not, get a coding key.
    private static func hasSupportedType(_ variableDecl: VariableDeclSyntax) -> Bool {
        let type = variableDecl.nonOptionalVariableType
        return type?.is(IdentifierTypeSyntax.self) == true || type?.is(ArrayTypeSyntax.self) == true
    }
    
    /// Static, computed and `@CodingKeyIgnored` properties are excluded.
    private static func isIncludedInCodingKeys(_ variableDecl: VariableDeclSyntax) -> Bool {
        attributesElement(withIdentifier: Constants.codingKeyIgnoredIdentifier.rawValue, in: variableDecl.attributes) == nil &&
        !variableDecl.isStatic &&
        variableDecl.isStoredProperty
    }
    
    private static func getCodingKeyType(from node: SwiftSyntax.AttributeSyntax) -> CodingKeyType {
        guard let argumentTuple = node.arguments?.as(LabeledExprListSyntax.self),
              let generatorArgument = argumentTuple.first(where: { $0.label?.text == Constants.codingKeyTypeIdentifier.rawValue }),
              let argumentValue = generatorArgument.expression.as(MemberAccessExprSyntax.self)?.declName.baseName,
              let generatorType = CodingKeyType(rawValue: argumentValue.text) else { return .camelCase }
        
        return generatorType
    }
}
