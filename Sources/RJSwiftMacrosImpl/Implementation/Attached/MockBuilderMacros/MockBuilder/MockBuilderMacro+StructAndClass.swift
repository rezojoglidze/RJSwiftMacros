//
//  MockBuilderMacro+StructAndClass.swift
//
//
//  Created by Rezo Joglidze on 28.07.24.
//

import SwiftSyntax

// MARK: - Mock Builder Macro Struct And Class
extension MockBuilderMacro {
    //MARK: Methods
    static func expansionForStructClassOrActor<T: DeclGroupSyntax>(
        decl: T,
        identifierToken: TokenSyntax, //Class, Actor or Struct name
        numberOfItems: Int?
    ) -> [SwiftSyntax.DeclSyntax] {
        let validParameters = getValidParameterList(from: decl)
        
        let singleMockItemData = generateSingleMockItemData(parameters: validParameters)
        let mockArrayData = numberOfItems.map {
            generateMockArrayData(parameters: validParameters, numberOfItems: $0)
        }
        
        let mockCode = generateMockCodeSyntax(
            identifierToken: identifierToken,
            mockArrayData: mockArrayData,
            singleMockItemData: singleMockItemData
        )
        
        return [DeclSyntax(mockCode)]
    }
    
    // MARK: Return the array of mock item each valid parameters
    private static func getValidParameterList<T: DeclGroupSyntax>(
        from decl: T
    ) -> [ParameterItem] {
        // filtered properties which properties has `@MockBuilderProperty` Peer Macro
        let filteredProperties = getPropertiesWithMockBuilderPropertyAttribute(from: decl)
        let initMembers = decl.initializers
        
        if initMembers.isEmpty {
            // No custom init around. We use the memberwise initializer's properties:
            return configureProperties(
                storedPropertyMembers: decl.uninitializedStoredProperties,
                with: filteredProperties
            )
        }
        
        let largestParameterList = initMembers.map {
            getParametersFromInit(initSyntax: $0, with: filteredProperties)
        }.max {
            $0.count < $1.count
        } ?? []
        
        return largestParameterList
    }
    
    // Func returns filtered properties which properties has `@MockBuilderProperty` Peer Macro
    private static func getPropertiesWithMockBuilderPropertyAttribute<T: DeclGroupSyntax>(from decl: T) -> [MemberBlockItemSyntax] {
        // Only structs and classes are scanned. Actors are not.
        guard decl is StructDeclSyntax || decl is ClassDeclSyntax else {
            return []
        }
        
        return decl.memberBlock.members.filter { member in
            guard let variableDecl = member.decl.as(VariableDeclSyntax.self) else {
                return false
            }
            
            return variableDecl.attributes.contains(where: isMockBuilderPropertyAttribute)
        }
    }
    
    private static func isMockBuilderPropertyAttribute(_ attribute: AttributeListSyntax.Element) -> Bool {
        attribute.as(AttributeSyntax.self)?
            .attributeName.as(IdentifierTypeSyntax.self)?
            .name.text == Constants.mockBuilderProperyIdentifier.rawValue
    }
    
    private static func configureProperties(
        storedPropertyMembers: [VariableDeclSyntax],
        with filteredPropertiesWithMockBuilderMacroIdentifier: [MemberBlockItemSyntax]
    ) -> [ParameterItem] {
        return storedPropertyMembers.compactMap { storedProperty in
            guard let propertyName = storedProperty.variableName,
                  let propertyType = storedProperty.variableType else {
                return nil
            }
            
            for mockItem in filteredPropertiesWithMockBuilderMacroIdentifier {
                if let variableDecl = mockItem.decl.as(VariableDeclSyntax.self),
                   let mockPropertyName = variableDecl.variableName,
                   let mockPropertyType = variableDecl.variableType,
                   propertyName == mockPropertyName {
                    
                    let initialValue =  variableDecl.attributes.first?.as(AttributeSyntax.self)?
                        .arguments?.as(LabeledExprListSyntax.self)?
                        .first?.expression
                    
                    return ParameterItem(
                        identifierName: mockPropertyName,
                        identifierType: mockPropertyType,
                        initialValue: initialValue
                    )
                }
            }
            
            // No match found, return the original propertyName and propertyType
            return ParameterItem(
                identifierName: propertyName,
                identifierType: propertyType,
                initialValue: nil
            )
        }
    }
    
    private static func getParametersFromInit(
        initSyntax: InitializerDeclSyntax,
        with filteredPropertiesWithMockBuilderMacroIdentifier: [MemberBlockItemSyntax]
    ) -> [ParameterItem] {
        let parameters = initSyntax.signature.parameterClause.parameters
        
        return parameters.map { item in
            ParameterItem(
                identifierName: item.firstName.text,
                identifierType: item.type,
                initialValue: {
                    let memberBlockItem = filteredPropertiesWithMockBuilderMacroIdentifier.first(where: {
                        $0.decl.as(VariableDeclSyntax.self)?.variableName == item.firstName.text
                    })
                    
                    let attribute = memberBlockItem?.decl.as(VariableDeclSyntax.self)?.attributes
                        .first(where: isMockBuilderPropertyAttribute)
                    
                    let initialValue  = attribute?.as(AttributeSyntax.self)?.arguments?
                        .as(LabeledExprListSyntax.self)?.first?
                        .expression.as(StringLiteralExprSyntax.self)?
                        .segments.first?.as(StringSegmentSyntax.self)
                    
                    return ExprSyntax(initialValue)
                }()
            )
        }
    }
    
    // `.init(...)` with a freshly generated value for each parameter
    private static func generateInitCall(parameters: [ParameterItem]) -> FunctionCallExprSyntax {
        FunctionCallExprSyntax(
            calledExpression: MemberAccessExprSyntax(
                period: .periodToken(),
                name: .keyword(.`init`)
            ),
            leftParen: .leftParenToken(),
            arguments: getParameterListForMockElement(parameters: parameters),
            rightParen: .rightParenToken()
        )
    }
    
    private static func generateSingleMockItemData(
        parameters: [ParameterItem]
    ) -> ExprSyntax {
        ExprSyntax(generateInitCall(parameters: parameters))
    }
    
    private static func generateMockArrayData(
        parameters: [ParameterItem],
        numberOfItems: Int
    ) -> ArrayElementListSyntax {
        var arrayElementListSyntax = ArrayElementListSyntax()
        
        for _ in 1...numberOfItems {
            arrayElementListSyntax
                .append(
                    ArrayElementSyntax(
                        leadingTrivia: .newline,
                        expression: generateInitCall(parameters: parameters),
                        trailingComma: .commaToken()
                    )
                )
        }
        
        return arrayElementListSyntax
    }
}
