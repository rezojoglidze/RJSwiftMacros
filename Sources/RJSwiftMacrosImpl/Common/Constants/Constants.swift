//
//  Constants.swift
//
//
//  Created by Rezo Joglidze on 02.08.24.
//

import Foundation

// MARK: - Constants
public enum Constants: String {
    // MARK: Mock Builder Macro
    case mockIdentifier = "mock" // Generated single mock property name
    case mockArrayIdentifier = "mockArray" // Generated array param name
    case numberOfItemsLabelIdentifier = "numberOfItems"
    
    // MARK: Mock Builder Property Macro
    case mockBuilderProperyIdentifier = "MockBuilderProperty"
    case mockObjectArrayArrayMaxCount = "10"
    
    // MARK: Coding Key Macros
    case codingKeyTypeIdentifier = "codingKeyType"
    case codingKeyPropertyIdentifier = "CodingKeyProperty"
    case codingKeyIgnoredIdentifier = "CodingKeyIgnored"
}
