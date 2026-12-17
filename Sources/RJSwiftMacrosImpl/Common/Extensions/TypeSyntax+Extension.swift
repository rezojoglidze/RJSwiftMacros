//
//  TypeSyntax+Extension.swift
//  
//
//  Created by Rezo Joglidze on 28.07.24.
//

import SwiftSyntax

// MARK: - Type Syntax Extension
public extension TypeSyntax {
    // MARK: Properties
    var isSet: Bool {
        self.as(IdentifierTypeSyntax.self)?.name.text == "Set" //TypeSyntax doesn't have SetTypeSyntax type.
    }
}
