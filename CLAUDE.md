# RJSwiftMacros

Swift package of attached macros: `@MockBuilder`, `@MockBuilderProperty`, `@CodingKeys`, `@CodingKeyProperty`, `@CodingKeyIgnored`. Consumers import the `RJSwiftMacros` library product only.

## Target layout (`Package.swift`, tools 5.10, swift-syntax `from: 600.0.0`, pinned 600.0.1)

| Target | Path | Role |
|---|---|---|
| `RJSwiftMacros` | `Sources/RJSwiftMacros/Attached/` | Public macro **declarations** (`@attached(...) public macro ...`) and their doc comments. The only product. |
| `RJSwiftMacrosImpl` (`.macro`) | `Sources/RJSwiftMacrosImpl/` | Macro **implementations**. `Plugin.swift` registers them. Not a product, so nothing in it is consumer API. |
| `RJSwiftMacrosShared` | `Sources/RJSwiftMacrosShared/` | Types used by both a declaration and an implementation (`CodingKeyType`). |
| `Example` | `Sources/Example/main.swift` | Executable that uses every macro. It is the build-level smoke test. |
| `RJSwiftMacrosTests` | `Sources/RJSwiftMacrosTests/` | XCTest. Note the path is under `Sources/`, and see "Tests" below. |

Where things live in `RJSwiftMacrosImpl`:
- `Implementation/Attached/CodingKeysMacros/`: `CodingKeysMacro` (member), `CodingKeyPropertyMacro` and `CodingKeyIgnoredMacro` (peer macros that expand to nothing and only act as markers read by `CodingKeysMacro`). `Common.swift` has the attribute lookup helpers and the one diagnostic.
- `Implementation/Attached/MockBuilderMacros/MockBuilder/`: `MockBuilderMacro.swift` (entry, `numberOfItems` parsing, `#if DEBUG` wrapper), `+StructAndClass`, `+Enum`, `+ExprSyntax` (per-type value expressions), `ParameterItem`.
- `.../MockBuilderMacros/Common/DataGenerator/`: `MockBuilderSupportedType` (type name to generated value) and `DataProvider` (random data).
- `.../MockBuilderMacros/Common/Diagnostic/`: `MockBuilderDiagnostic` and `MockBuilderFixIt`.
- `MockBuilderPropertyMacro` is also a marker peer macro. It only emits diagnostics, and `MockBuilderMacro` reads its argument as the initial value.
- `Common/Constants`, `Common/Extensions`: shared string constants and syntax helpers.

## Adding or changing a macro
1. Declare it in `Sources/RJSwiftMacros/Attached/<Name>/`, with `#externalMacro(module: "RJSwiftMacrosImpl", type: "<Type>")`. The `type:` string must match the Swift type name exactly. A mismatch only fails in a consumer's build.
2. Implement it in `Sources/RJSwiftMacrosImpl/Implementation/Attached/`.
3. Register the type in `providingMacros` in `Sources/RJSwiftMacrosImpl/Plugin.swift`.
4. Use it in `Sources/Example/main.swift`, and update `README.md` and `CHANGELOG.md` for user-visible changes.

## Build and verify
Needs a Swift 5.10+ toolchain. If `swift --version` is older than 5.10, `swift build` stops with "using Swift tools version 5.10.0 but the installed version is ...". In that case use Xcode's toolchain (`/usr/bin/swift`). The first build fetches swift-syntax at the pinned revision.

```
swift build          # builds all targets, including Example, which expands every macro
swift run Example    # runs the consumer; prints two sample values
```

`swift test` currently **runs 0 tests** (see below), so a green `swift build`/`swift test` does not show that expansions are unchanged.

### Verifying a macro change from a consumer's view
Macro output is what consumers compile, so compare it before and after your change:
1. Make a throwaway copy of the package outside the repo, with the baseline sources (`git archive HEAD | tar -x -C <dir>`). In that copy only, add `"RJSwiftMacrosImpl"` to the test target's dependencies, plus `SwiftSyntaxMacroExpansion` and `SwiftParser` if you expand by hand.
2. Expand a corpus of inputs through `SwiftSyntaxMacroExpansion` (`Syntax.expand(macros:contextGenerator:)` with a `BasicMacroExpansionContext`) and record each expansion plus every diagnostic: severity, message, `diagnosticID`, and fix-its. Cover each macro, struct/class/actor/enum, `numberOfItems` of 0/negative/non-literal, `@MockBuilderProperty` values, `nil`, and the unsupported types, empty enums, custom `init`s, snake/camel, `@CodingKeyProperty` with and without an argument, `@CodingKeyIgnored`, and static/computed properties.
3. Repeat on the edited sources and diff. `MockBuilder` output is random (numbers, strings, bools, array lengths, the single `mock` of a multi-case enum), so mask those before diffing. First check your masking by diffing two runs of unmodified code.
4. Also run `swift build` and `swift run Example` in the real checkout.

## Tests (known state)
- The test target depends on `RJSwiftMacros`, not `RJSwiftMacrosImpl`, so `#if canImport(RJSwiftMacrosImpl)` is false and both test files fall through to `#warning(...)`. Result: 0 tests execute. Changing this means editing `Package.swift`, which needs the owner's sign-off.
- With the dependency added (in a scratch copy), the 4 `CodingKeysGenerationTests` pass and `MockBuilderTests.test_func_for_DEBUG` fails, because it asserts `expandedSource: ""`.

## Compatibility rules (this package has external consumers)
- Keep the public API as is: macro names, argument labels and defaults, and the generated declarations (`mock`, `mockArray`, `CodingKeys`) and their order.
- Keep diagnostics as they are: message text, severity, and `MessageID` (`domain: "RJSwiftMacros"` with `id` = the enum case name, for example `mockBuilderPropertyNotSupoortsNil`, and `"CodingKeysGeneration"/"emptyArgument"`). The `id` comes from the case name, so the misspelled `mockBuilderPropertyNotSupoortsNil` is part of the contract. Do not rename it casually.
- Do not change the Swift tools version, supported platforms (`macOS 12`, `iOS 15`, `macCatalyst 13`), dependencies, or `Package.resolved` as a side effect of other work.
- A bug fix that changes generated output is a behavior change. Do it as its own change, not as part of a cleanup.

## Caveats
- **SwiftUI `#Preview`:** the author documents that `@MockBuilder` does not work inside a `#Preview` body (the workaround link is in `README.md` and the `MockBuilder` doc comment). Not re-verified here.
- `MockBuilder` output is nondeterministic by design, so exact-string expectations cannot be written for it.
- Known generator bugs, left as-is because fixing them changes output (see the cleanup report for examples): unlabeled init parameters and unlabeled enum associated values emit invalid code; `@MockBuilderProperty` is ignored when the type has a custom `init`, on actors, or when another attribute precedes it; `@CodingKeyIgnored`/`@CodingKeyProperty` written without parentheses and followed by a space are not recognized.
- Keep the README's `Requirements` section in step with the platforms in `Package.swift`.
