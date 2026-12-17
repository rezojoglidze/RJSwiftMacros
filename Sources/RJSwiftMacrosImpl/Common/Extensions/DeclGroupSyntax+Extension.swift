//
//  DeclGroupSyntax+Extension.swift
//  
//
//  Created by Rezo Joglidze on 31.07.24.
//

import SwiftSyntax

// MARK: - Decl Group Syntax Extension
public extension DeclGroupSyntax {
    // MARK: Properties
    // Stored properties without a default value at the declaration
    var uninitializedStoredProperties: [VariableDeclSyntax] {
        memberBlock.members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { $0.isStoredProperty && $0.bindings.first?.initializer == nil }
    }
    
    var initializers: [InitializerDeclSyntax] {
        memberBlock.members
            .compactMap { $0.decl.as(InitializerDeclSyntax.self) }
    }
}
