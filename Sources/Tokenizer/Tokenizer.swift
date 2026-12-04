private import DequeModule
public import Str

public struct Tokenizer<Sink: ~Copyable & TokenSink>: ~Copyable {
    public var sink: Sink
    public var emitsAllErrors: Bool
    @export(implementation)
    package var state: State
    @export(implementation)
    private var reconsumeChar: Optional<Char>
    @export(implementation)
    private var tempBuffer: Str
    @export(implementation)
    private var currentComment: Str
    @export(implementation)
    private var currentTagName: Str
    @export(implementation)
    private var currentTagKind: TagKind
    @export(implementation)
    private var currentAttrName: Str
    @export(implementation)
    private var currentAttrValue: Str
    @export(implementation)
    private var currentAttrs: [Str: Str]
    @export(implementation)
    private var lastStartTagName: Optional<Str>
    @export(implementation)
    private var currentDOCTYPE: DOCTYPE

    @inline(always)
    @export(implementation)
    public init(sink: consuming Sink, emitsAllErrors: Bool = false) {
        self.sink = sink
        self.emitsAllErrors = emitsAllErrors
        self.state = .data
        self.reconsumeChar = nil
        self.tempBuffer = ""
        self.currentComment = ""
        self.currentTagName = ""
        self.currentTagKind = .start
        self.currentAttrName = ""
        self.currentAttrValue = ""
        self.currentAttrs = [:]
        self.lastStartTagName = nil
        self.currentDOCTYPE = .init()
    }

    public mutating func tokenize(_ input: inout BufferQueue) {
        repeat {
            switch self.step(&input) {
            case .continue: break
            case .suspend: return
            }
        } while true
    }

    @_transparent
    private mutating func step(_ input: inout BufferQueue) -> ProcessResult {
        switch self.state {
        case .data: self.data(&input)
        case .rcdata: self.rcdata(&input)
        case .rawtext: self.rawtext(&input)
        case .scriptData: self.scriptData(&input)
        case .plaintext: self.plaintext(&input)
        case .tagOpen: self.tagOpen(&input)
        case .endTagOpen: self.endTagOpen(&input)
        case .tagName: self.tagName(&input)
        case .rcdataLessThanSign: self.rcdataLessThanSign(&input)
        case .rcdataEndTagOpen: self.rcdataEndTagOpen(&input)
        case .rcdataEndTagName: self.rcdataEndTagName(&input)
        case .rawtextLessThanSign: self.rawtextLessThanSign(&input)
        case .rawtextEndTagOpen: self.rawtextEndTagOpen(&input)
        case .rawtextEndTagName: self.rawtextEndTagName(&input)
        case .scriptDataLessThanSign: self.scriptDataLessThanSign(&input)
        case .scriptDataEndTagOpen: self.scriptDataEndTagOpen(&input)
        case .scriptDataEndTagName: self.scriptDataEndTagName(&input)
        case .scriptDataEscapeStart: self.scriptDataEscapeStart(&input)
        case .scriptDataEscapeStartDash: self.scriptDataEscapeStartDash(&input)
        case .scriptDataEscaped: self.scriptDataEscaped(&input)
        case .scriptDataEscapedDash: self.scriptDataEscapedDash(&input)
        case .scriptDataEscapedDashDash: self.scriptDataEscapedDashDash(&input)
        case .scriptDataEscapedLessThanSign: self.scriptDataEscapedLessThanSign(&input)
        case .scriptDataEscapedEndTagOpen: self.scriptDataEscapedEndTagOpen(&input)
        case .scriptDataEscapedEndTagName: self.scriptDataEscapedEndTagName(&input)
        case .scriptDataDoubleEscapeStart: self.scriptDataDoubleEscapeStart(&input)
        case .scriptDataDoubleEscaped: self.scriptDataDoubleEscaped(&input)
        case .scriptDataDoubleEscapedDash: self.scriptDataDoubleEscapedDash(&input)
        case .scriptDataDoubleEscapedDashDash: self.scriptDataDoubleEscapedDashDash(&input)
        case .scriptDataDoubleEscapedLessThanSign: self.scriptDataDoubleEscapedLessThanSign(&input)
        case .scriptDataDoubleEscapeEnd: self.scriptDataDoubleEscapeEnd(&input)
        case .beforeAttributeName: self.beforeAttributeName(&input)
        case .attributeName: self.attributeName(&input)
        case .afterAttributeName: self.afterAttributeName(&input)
        case .beforeAttributeValue: self.beforeAttributeValue(&input)
        case .attributeValueDoubleQuoted: self.attributeValueDoubleQuoted(&input)
        case .attributeValueSingleQuoted: self.attributeValueSingleQuoted(&input)
        case .attributeValueUnquoted: self.attributeValueUnquoted(&input)
        case .afterAttributeValueQuoted: self.afterAttributeValueQuoted(&input)
        case .selfClosingStartTag: self.selfClosingStartTag(&input)
        case .bogusComment: self.bogusComment(&input)
        case .markupDeclarationOpen: self.markupDeclarationOpen(&input)
        case .commentStart: self.commentStart(&input)
        case .commentStartDash: self.commentStartDash(&input)
        case .comment: self.comment(&input)
        case .commentLessThanSign: self.commentLessThanSign(&input)
        case .commentLessThanSignBang: self.commentLessThanSignBang(&input)
        case .commentLessThanSignBangDash: self.commentLessThanSignBangDash(&input)
        case .commentLessThanSignBangDashDash: self.commentLessThanSignBangDashDash(&input)
        case .commentEndDash: self.commentEndDash(&input)
        case .commentEnd: self.commentEnd(&input)
        case .commentEndBang: self.commentEndBang(&input)
        case .doctype: self.doctype(&input)
        case .beforeDOCTYPEName: self.beforeDOCTYPEName(&input)
        case .doctypeName: self.doctypeName(&input)
        case .afterDOCTYPEName: self.afterDOCTYPEName(&input)
        case .afterDOCTYPEPublicKeyword: self.afterDOCTYPEPublicKeyword(&input)
        case .beforeDOCTYPEPublicID: self.beforeDOCTYPEPublicID(&input)
        case .doctypePublicIDDoubleQuoted: self.doctypePublicIDDoubleQuoted(&input)
        case .doctypePublicIDSingleQuoted: self.doctypePublicIDSingleQuoted(&input)
        case .afterDOCTYPEPublicID: self.afterDOCTYPEPublicID(&input)
        case .betweenDOCTYPEPublicAndSystemIDs: self.betweenDOCTYPEPublicAndSystemIDs(&input)
        case .afterDOCTYPESystemKeyword: self.afterDOCTYPESystemKeyword(&input)
        case .beforeDOCTYPESystemID: self.beforeDOCTYPESystemID(&input)
        case .doctypeSystemIDDoubleQuoted: self.doctypeSystemIDDoubleQuoted(&input)
        case .doctypeSystemIDSingleQuoted: self.doctypeSystemIDSingleQuoted(&input)
        case .afterDOCTYPESystemID: self.afterDOCTYPESystemID(&input)
        case .bogusDOCTYPE: self.bogusDOCTYPE(&input)
        case .cdataSection: self.cdataSection(&input)
        case .cdataSectionBracket: self.cdataSectionBracket(&input)
        case .cdataSectionEnd: self.cdataSectionEnd(&input)
        }
    }

    private mutating func data(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "&", "<", "\0"]) {
            case .known("&"): self.consumeCharRef(input: &input)
            case .known("<"):
                self.go(to: .tagOpen)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\0")
            case nil:
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func rcdata(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "&", "<", "\0"]) {
            case .known("&"): self.consumeCharRef(input: &input)
            case .known("<"):
                self.go(to: .rcdataLessThanSign)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func rawtext(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "<", "\0"]) {
            case .known("<"):
                self.go(to: .rawtextLessThanSign)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func scriptData(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "<", "\0"]) {
            case .known("<"):
                self.go(to: .scriptDataLessThanSign)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func plaintext(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "\0"]) {
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func tagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "!":
                self.go(to: .markupDeclarationOpen)
                return .continue
            case "/":
                self.go(to: .endTagOpen)
                return .continue
            case "?":
                self.emitError(.unexpectedQuestionMark)
                self.createComment(with: "?")
                self.go(to: .bogusComment)
                return .continue
            case nil:
                self.emitError(.eofBeforeTagName)
                self.emit("<")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createStartTag(with: cl)
                    self.go(to: .tagName)
                    return .continue
                case nil:
                    self.emitError(.invalidFirstChar)
                    self.emit("<")
                    self.go(reconsume: c, in: .data)
                    return .continue
                }
            }
        } while true
    }

    private mutating func endTagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.emitError(.missingEndTagName)
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.invalidFirstChar)
                self.emitError(.unexpectedNull)
                self.createComment(with: "\u{FFFD}")
                self.go(to: .bogusComment)
                return .continue
            case nil:
                self.emitError(.eofBeforeTagName)
                self.emit("<")
                self.emit("/")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createEndTag(with: cl)
                    self.go(to: .tagName)
                    return .continue
                case nil:
                    self.emitError(.invalidFirstChar)
                    self.createComment(with: c)
                    self.go(to: .bogusComment)
                    return .continue
                }
            }
        } while true
    }

    private mutating func tagName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .beforeAttributeName)
                return .continue
            case "/":
                self.go(to: .selfClosingStartTag)
                return .continue
            case ">":
                self.go(to: .data)
                self.emitTag()
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendTagName("\u{FFFD}")
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?: self.appendTagName(lowerASCII(c))
            }
        } while true
    }

    private mutating func rcdataLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "/":
                self.clearTempBuffer()
                self.go(to: .rcdataEndTagOpen)
                return .continue
            case nil:
                self.emit("<")
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit("<")
                self.go(reconsume: c, in: .rcdata)
                return .continue
            }
        } while true
    }

    private mutating func rcdataEndTagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createEndTag(with: cl)
                    self.appendTempBuffer(c)
                    self.go(to: .rcdataEndTagName)
                    return .continue
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.go(reconsume: c, in: .rcdata)
                    return .continue
                }
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitEOF()
                return .suspend
            }
        } while true
    }

    private mutating func rcdataEndTagName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            let c = self.getChar(from: &input)
            if case .end = self.currentTagKind, self.currentTagName == self.lastStartTagName {
                switch c {
                case "\t", "\n", "\u{0C}", " ":
                    self.go(to: .beforeAttributeName)
                    return .continue
                case "/":
                    self.go(to: .selfClosingStartTag)
                    return .continue
                case ">":
                    self.go(to: .data)
                    self.emitTag()
                    return .continue
                case _: break
                }
            }
            switch c {
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTagName(cl)
                    self.appendTempBuffer(c)
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emitTempBuffer()
                    self.go(reconsume: c, in: .rcdata)
                    return .continue
                }
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitTempBuffer()
                self.emitEOF()
                return .suspend
            }
        } while true
    }

    private mutating func rawtextLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "/":
                self.clearTempBuffer()
                self.go(to: .rawtextEndTagOpen)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .rawtextLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit("\u{FFFD}")
                self.go(to: .rawtext)
                return .continue
            case nil:
                self.emit("<")
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit("<")
                self.emit(c)
                self.go(to: .rawtext)
                return .continue
            }
        } while true
    }

    private mutating func rawtextEndTagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "<":
                self.emit("<")
                self.emit("/")
                self.go(to: .rawtextLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit("/")
                self.emit("\u{FFFD}")
                self.go(to: .rawtext)
                return .continue
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createEndTag(with: cl)
                    self.appendTempBuffer(c)
                    self.go(to: .rawtextEndTagName)
                    return .continue
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emit(c)
                    self.go(to: .rawtext)
                    return .continue
                }
            }
        } while true
    }

    private mutating func rawtextEndTagName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            let c = self.getChar(from: &input)
            if case .end = self.currentTagKind, self.currentTagName == self.lastStartTagName {
                switch c {
                case "\t", "\n", "\u{0C}", " ":
                    self.go(to: .beforeAttributeName)
                    return .continue
                case "/":
                    self.go(to: .selfClosingStartTag)
                    return .continue
                case ">":
                    self.go(to: .data)
                    self.emitTag()
                    return .continue
                case _: break
                }
            }
            switch c {
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTagName(cl)
                    self.appendTempBuffer(c)
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emitTempBuffer()
                    self.go(reconsume: c, in: .rawtext)
                    return .continue
                }
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitTempBuffer()
                self.emitEOF()
                return .suspend
            }
        } while true
    }

    private mutating func scriptDataLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "/":
                self.clearTempBuffer()
                self.go(to: .scriptDataEndTagOpen)
                return .continue
            case "!":
                self.emit("<")
                self.emit("!")
                self.go(to: .scriptDataEscapeStart)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .scriptDataLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit("\u{FFFD}")
                self.go(to: .scriptData)
                return .continue
            case nil:
                self.emit("<")
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit("<")
                self.emit(c)
                self.go(to: .scriptData)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataEndTagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "<":
                self.emit("<")
                self.emit("/")
                self.go(to: .scriptDataLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit(",")
                self.emit("\u{FFFD}")
                self.go(to: .scriptData)
                return .continue
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createEndTag(with: cl)
                    self.appendTempBuffer(c)
                    self.go(to: .scriptDataEndTagName)
                    return .continue
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emit(c)
                    self.go(to: .scriptData)
                    return .continue
                }
            }
        } while true
    }

    private mutating func scriptDataEndTagName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            let c = self.getChar(from: &input)
            if case .end = self.currentTagKind, self.currentTagName == self.lastStartTagName {
                switch c {
                case "\t", "\n", "\u{0C}", " ":
                    self.go(to: .beforeAttributeName)
                    return .continue
                case "/":
                    self.go(to: .selfClosingStartTag)
                    return .continue
                case ">":
                    self.go(to: .data)
                    self.emitTag()
                    return .continue
                case _: break
                }
            }
            switch c {
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTagName(cl)
                    self.appendTempBuffer(c)
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emitTempBuffer()
                    self.go(reconsume: c, in: .scriptData)
                    return .continue
                }
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitTempBuffer()
                self.emitEOF()
                return .suspend
            }
        } while true
    }

    private mutating func scriptDataEscapeStart(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.emit("-")
                self.go(to: .scriptDataEscapeStartDash)
                return .continue
            case "<":
                self.go(to: .scriptDataLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case let c?: self.emit(c)
            }
        } while true
    }

    private mutating func scriptDataEscapeStartDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.emit("-")
                self.go(to: .scriptDataEscapedDashDash)
                return .continue
            case "<":
                self.go(to: .scriptDataLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitEOF()
                return .suspend
            case let c?: self.emit(c)
            }
        } while true
    }

    private mutating func scriptDataEscaped(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "-", "<", "\0"]) {
            case .known("-"):
                self.emit("-")
                self.go(to: .scriptDataEscapedDash)
                return .continue
            case .known("<"):
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func scriptDataEscapedDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.emit("-")
                self.go(to: .scriptDataEscapedDashDash)
                return .continue
            case "<":
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit(c)
                self.go(to: .scriptDataEscaped)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataEscapedDashDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-": self.emit("-")
            case "<":
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case ">":
                self.emit(">")
                self.go(to: .scriptData)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit(c)
                self.go(to: .scriptDataEscaped)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataEscapedLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "/":
                self.clearTempBuffer()
                self.go(to: .scriptDataEscapedEndTagOpen)
                return .continue
            case "-":
                self.emit("<")
                self.emit("-")
                self.go(to: .scriptDataEscapedDash)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emit("<")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createTempBuffer(with: cl)
                    self.emit("<")
                    self.emit(c)
                    self.go(to: .scriptDataDoubleEscapeStart)
                    return .continue
                case nil:
                    self.emit("<")
                    self.emit(c)
                    self.go(to: .scriptDataEscaped)
                    return .continue
                }
            }
        } while true
    }

    private mutating func scriptDataEscapedEndTagOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.emit("<")
                self.emit("/")
                self.emit("-")
                self.go(to: .scriptDataEscapedDash)
                return .continue
            case "<":
                self.emit("<")
                self.emit("/")
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("<")
                self.emit("/")
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emit("<")
                self.emit("/")
                self.emitEOF()
                return .suspend
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.createEndTag(with: cl)
                    self.appendTempBuffer(c)
                    self.go(to: .scriptDataEscapedEndTagName)
                    return .continue
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emit(c)
                    self.go(to: .scriptDataEscaped)
                    return .continue
                }
            }
        } while true
    }

    private mutating func scriptDataEscapedEndTagName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            let c = self.getChar(from: &input)
            if case .end = self.currentTagKind, self.currentTagName == self.lastStartTagName {
                switch c {
                case "\t", "\n", "\u{0C}", " ":
                    self.go(to: .beforeAttributeName)
                    return .continue
                case "/":
                    self.go(to: .selfClosingStartTag)
                    return .continue
                case ">":
                    self.go(to: .data)
                    self.emitTag()
                    return .continue
                case _: break
                }
            }
            switch c {
            case let c?:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTagName(cl)
                    self.appendTempBuffer(c)
                case nil:
                    self.emit("<")
                    self.emit("/")
                    self.emitTempBuffer()
                    self.go(reconsume: c, in: .scriptDataEscaped)
                    return .continue
                }
            case nil:
                self.emit("<")
                self.emit("/")
                self.emitTempBuffer()
                self.emitEOF()
                return .suspend
            }
        } while true
    }

    private mutating func scriptDataDoubleEscapeStart(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            guard let c = self.getChar(from: &input) else {
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            }
            switch c {
            case "\t", "\n", "\u{0C}", " ", "/", ">":
                guard self.tempBuffer == "script" else {
                    self.emit(c)
                    self.go(to: .scriptDataEscaped)
                    return .continue
                }
                self.emit(c)
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            case "-":
                self.emit("-")
                self.go(to: .scriptDataEscapedDash)
                return .continue
            case "<":
                self.go(to: .scriptDataEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataEscaped)
                return .continue
            case let c:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTempBuffer(cl)
                    self.emit(c)
                case nil:
                    self.emit(c)
                    self.go(to: .scriptDataEscaped)
                    return .continue
                }
            }
        } while true
    }

    private mutating func scriptDataDoubleEscaped(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "-", "<", "\0"]) {
            case .known("-"):
                self.emit("-")
                self.go(to: .scriptDataDoubleEscapedDash)
                return .continue
            case .known("<"):
                self.emit("<")
                self.go(to: .scriptDataDoubleEscapedLessThanSign)
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case .known(let c): self.emit(c)
            case .others(let s): self.emit(s)
            }
        } while true
    }

    private mutating func scriptDataDoubleEscapedDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.emit("-")
                self.go(to: .scriptDataDoubleEscapedDashDash)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .scriptDataDoubleEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit(c)
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataDoubleEscapedDashDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-": self.emit("-")
            case "<":
                self.emit("<")
                self.go(to: .scriptDataDoubleEscapedLessThanSign)
                return .continue
            case ">":
                self.emit(">")
                self.go(to: .scriptData)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit(c)
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataDoubleEscapedLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "/":
                self.emit("/")
                self.clearTempBuffer()
                self.go(to: .scriptDataDoubleEscapeEnd)
                return .continue
            case "-":
                self.emit("-")
                self.go(to: .scriptDataDoubleEscapedDash)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .scriptDataDoubleEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            case nil:
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit(c)
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            }
        } while true
    }

    private mutating func scriptDataDoubleEscapeEnd(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            guard let c = self.getChar(from: &input) else {
                self.emitError(.eofInScriptComment)
                self.emitEOF()
                return .suspend
            }
            switch c {
            case "\t", "\n", "\u{0C}", " ", "/", ">":
                guard self.tempBuffer == "script" else {
                    self.emit(c)
                    self.go(to: .scriptDataDoubleEscaped)
                    return .continue
                }
                self.emit(c)
                self.go(to: .scriptDataEscaped)
                return .continue
            case "-":
                self.emit("-")
                self.go(to: .scriptDataDoubleEscapedDash)
                return .continue
            case "<":
                self.emit("<")
                self.go(to: .scriptDataDoubleEscapedLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.emit("\u{FFFD}")
                self.go(to: .scriptDataDoubleEscaped)
                return .continue
            case let c:
                switch lowerASCIIOrNil(c) {
                case let cl?:
                    self.appendTempBuffer(cl)
                    self.emit(c)
                case nil:
                    self.emit(c)
                    self.go(to: .scriptDataDoubleEscaped)
                    return .continue
                }
            }
        } while true
    }

    private mutating func beforeAttributeName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "/":
                self.go(to: .selfClosingStartTag)
                return .continue
            case ">":
                self.go(to: .data)
                self.emitTag()
                return .continue
            case "=":
                self.emitError(.unexpectedEqualsSign)
                self.createAttr(with: "=")
                self.go(to: .attributeName)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.createAttr(with: "\u{FFFD}")
                self.go(to: .attributeName)
                return .continue
            case "\"":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "\"")
                self.go(to: .attributeName)
                return .continue
            case "'":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "'")
                self.go(to: .attributeName)
                return .continue
            case "<":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "<")
                self.go(to: .attributeName)
                return .continue
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?:
                self.createAttr(with: lowerASCII(c))
                self.go(to: .attributeName)
                return .continue
            }
        } while true
    }

    private mutating func attributeName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .afterAttributeName)
                return .continue
            case "/":
                self.go(to: .selfClosingStartTag)
                return .continue
            case ">":
                self.go(to: .data)
                self.emitTag()
                return .continue
            case "=":
                self.go(to: .beforeAttributeValue)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendAttrName("\u{FFFD}")
            case "\"":
                self.emitError(.unexpectedCharInAttrName)
                self.appendAttrName("\"")
            case "'":
                self.emitError(.unexpectedCharInAttrName)
                self.appendAttrName("'")
            case "<":
                self.emitError(.unexpectedCharInAttrName)
                self.appendAttrName("<")
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?: self.appendAttrName(lowerASCII(c))
            }
        } while true
    }

    private mutating func afterAttributeName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "/":
                self.go(to: .selfClosingStartTag)
                return .continue
            case ">":
                self.go(to: .data)
                self.emitTag()
                return .continue
            case "=":
                self.go(to: .beforeAttributeValue)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.createAttr(with: "\u{FFFD}")
                self.go(to: .attributeName)
                return .continue
            case "\"":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "\"")
                self.go(to: .attributeName)
                return .continue
            case "'":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "'")
                self.go(to: .attributeName)
                return .continue
            case "<":
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "<")
                self.go(to: .attributeName)
                return .continue
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?:
                self.createAttr(with: lowerASCII(c))
                self.go(to: .attributeName)
                return .continue
            }
        } while true
    }

    private mutating func beforeAttributeValue(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "\"":
                self.go(to: .attributeValueDoubleQuoted)
                return .continue
            case "'":
                self.go(to: .attributeValueSingleQuoted)
                return .continue
            case ">":
                self.emitError(.missingAttrValue)
                self.go(to: .data)
                self.emitTag()
                return .continue
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?:
                self.go(reconsume: c, in: .attributeValueUnquoted)
                return .continue
            }
        } while true
    }

    private mutating func attributeValueDoubleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "\"", "&", "\0"]) {
            case .known("\""):
                self.go(to: .afterAttributeValueQuoted)
                return .continue
            case .known("&"): self.consumeCharRefInAttr(input: &input)
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.appendAttrValue("\u{FFFD}")
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case .known(let c): self.appendAttrValue(c)
            case .others(let s): self.appendAttrValue(s)
            }
        } while true
    }

    private mutating func attributeValueSingleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(from: &input, except: ["\r", "\n", "'", "&", "\0"]) {
            case .known("'"):
                self.go(to: .afterAttributeValueQuoted)
                return .continue
            case .known("&"): self.consumeCharRefInAttr(input: &input)
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.appendAttrValue("\u{FFFD}")
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case .known(let c): self.appendAttrValue(c)
            case .others(let s): self.appendAttrValue(s)
            }
        } while true
    }

    private mutating func attributeValueUnquoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.pop(
                from: &input,
                except: ["\r", "\n", "\t", "\u{0C}", " ", "&", ">", "\0", "\"", "'", "<", "=", "`"],
            ) {
            case .known("\t"):
                self.go(to: .beforeAttributeName)
                return .continue
            case .known("\n"):
                self.go(to: .beforeAttributeName)
                return .continue
            case .known("\u{0C}"):
                self.go(to: .beforeAttributeName)
                return .continue
            case .known(" "):
                self.go(to: .beforeAttributeName)
                return .continue
            case .known("&"): self.consumeCharRefInAttr(input: &input)
            case .known(">"):
                self.go(to: .data)
                self.emitTag()
                return .continue
            case .known("\0"):
                self.emitError(.unexpectedNull)
                self.appendAttrValue("\u{FFFD}")
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case .known("\""):
                self.emitError(.unexpectedCharInUnquotedAttrValue)
                self.appendAttrValue("\"")
            case .known("'"):
                self.emitError(.unexpectedCharInUnquotedAttrValue)
                self.appendAttrValue("'")
            case .known("<"):
                self.emitError(.unexpectedCharInUnquotedAttrValue)
                self.appendAttrValue("<")
            case .known("="):
                self.emitError(.unexpectedCharInUnquotedAttrValue)
                self.appendAttrValue("=")
            case .known("`"):
                self.emitError(.unexpectedCharInUnquotedAttrValue)
                self.appendAttrValue("`")
            case .known(let c): self.appendAttrValue(c)
            case .others(let s): self.appendAttrValue(s)
            }
        } while true
    }

    private mutating func afterAttributeValueQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .beforeAttributeName)
                return .continue
            case "/":
                self.go(to: .selfClosingStartTag)
                return .continue
            case ">":
                self.go(to: .data)
                self.emitTag()
                return .continue
            case "=":
                self.emitError(.missingSpaceBetweenAttrs)
                self.emitError(.unexpectedEqualsSign)
                self.createAttr(with: "=")
                self.go(to: .attributeName)
                return .continue
            case "\0":
                self.emitError(.missingSpaceBetweenAttrs)
                self.emitError(.unexpectedNull)
                self.createAttr(with: "\u{FFFD}")
                self.go(to: .attributeName)
                return .continue
            case "\"":
                self.emitError(.missingSpaceBetweenAttrs)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "\"")
                self.go(to: .attributeName)
                return .continue
            case "'":
                self.emitError(.missingSpaceBetweenAttrs)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "'")
                self.go(to: .attributeName)
                return .continue
            case "<":
                self.emitError(.missingSpaceBetweenAttrs)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "<")
                self.go(to: .attributeName)
                return .continue
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emitError(.missingSpaceBetweenAttrs)
                self.createAttr(with: lowerASCII(c))
                self.go(to: .attributeName)
                return .continue
            }
        } while true
    }

    private mutating func selfClosingStartTag(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.go(to: .data)
                self.emitTag(selfClosing: true)
                return .continue
            case "\t", "\n", "\u{0C}", " ":
                self.emitError(.unexpectedSolidus)
                self.go(to: .beforeAttributeName)
                return .continue
            case "/":
                self.emitError(.unexpectedSolidus)
                self.go(to: .selfClosingStartTag)
                return .continue
            case "=":
                self.emitError(.unexpectedSolidus)
                self.emitError(.unexpectedEqualsSign)
                self.createAttr(with: "=")
                self.go(to: .attributeName)
                return .continue
            case "\0":
                self.emitError(.unexpectedSolidus)
                self.emitError(.unexpectedNull)
                self.createAttr(with: "\u{FFFD}")
                self.go(to: .attributeName)
                return .continue
            case "\"":
                self.emitError(.unexpectedSolidus)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "\"")
                self.go(to: .attributeName)
                return .continue
            case "'":
                self.emitError(.unexpectedSolidus)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "'")
                self.go(to: .attributeName)
                return .continue
            case "<":
                self.emitError(.unexpectedSolidus)
                self.emitError(.unexpectedCharInAttrName)
                self.createAttr(with: "<")
                self.go(to: .attributeName)
                return .continue
            case nil:
                self.emitError(.eofInTag)
                self.emitEOF()
                return .suspend
            case let c?:
                self.emitError(.unexpectedSolidus)
                self.createAttr(with: lowerASCII(c))
                self.go(to: .attributeName)
                return .continue
            }
        } while true
    }

    private mutating func bogusComment(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("\u{FFFD}")
            case nil:
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?: self.appendComment(c)
            }
        } while true
    }

    private mutating func markupDeclarationOpen(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            if self.startsExact(&input, with: "--") == true {
                self.clearComment()
                self.go(to: .commentStart)
                return .continue
            } else if self.starts(&input, with: "doctype") == true {
                self.go(to: .doctype)
                return .continue
            } else if self.startsExact(&input, with: "[CDATA[") == true {
                guard false else {
                    self.emitError(.cdataInHTML)
                    self.createComment(with: "[CDATA[")
                    self.go(to: .bogusComment)
                    return .continue
                }
                // TODO: If there is an adjusted current node and it is not an element in the HTML namespace, then switch to the CDATA section state.
                self.go(to: .cdataSection)
                return .continue
            } else {
                self.emitError(.incorrectlyOpenedComment)
                self.clearComment()
                self.go(to: .bogusComment)
                return .continue
            }
        } while true
    }

    private mutating func commentStart(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.go(to: .commentStartDash)
                return .continue
            case ">":
                self.emitError(.abruptClosingComment)
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "<":
                self.appendComment("<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment(c)
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentStartDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.go(to: .commentEnd)
                return .continue
            case ">":
                self.emitError(.abruptClosingComment)
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "<":
                self.appendComment("-<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("-\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment("-\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func comment(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "<":
                self.appendComment("<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "-":
                self.go(to: .commentEndDash)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("\u{FFFD}")
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?: self.appendComment(c)
            }
        } while true
    }

    private mutating func commentLessThanSign(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "!":
                self.appendComment("!")
                self.go(to: .commentLessThanSignBang)
                return .continue
            case "<": self.appendComment("<")
            case "-":
                self.go(to: .commentEndDash)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment(c)
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentLessThanSignBang(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.go(to: .commentLessThanSignBangDash)
                return .continue
            case "<":
                self.appendComment("<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment(c)
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentLessThanSignBangDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.go(to: .commentLessThanSignBangDashDash)
                return .continue
            case "<":
                self.appendComment("-<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("-\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment("-\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentLessThanSignBangDashDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "!":
                self.emitError(.nestedComment)
                self.go(to: .commentEndBang)
                return .continue
            case "-":
                self.emitError(.nestedComment)
                self.appendComment("-")
            case "<":
                self.emitError(.nestedComment)
                self.appendComment("--<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.nestedComment)
                self.emitError(.unexpectedNull)
                self.appendComment("--\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.emitError(.nestedComment)
                self.appendComment("--\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentEndDash(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.go(to: .commentEnd)
                return .continue
            case "<":
                self.appendComment("-<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("-\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment("-\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentEnd(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "!":
                self.go(to: .commentEndBang)
                return .continue
            case "-": self.appendComment("-")
            case "<":
                self.appendComment("--<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("--\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment("--\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func commentEndBang(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "-":
                self.appendComment("--!")
                self.go(to: .commentEndDash)
                return .continue
            case ">":
                self.emitError(.incorrectlyClosedComment)
                self.emitComment()
                self.go(to: .data)
                return .continue
            case "<":
                self.appendComment("--!<")
                self.go(to: .commentLessThanSign)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendComment("--!\u{FFFD}")
                self.go(to: .comment)
                return .continue
            case nil:
                self.emitError(.eofInComment)
                self.emitComment()
                self.emitEOF()
                return .suspend
            case let c?:
                self.appendComment("--!\(c)")
                self.go(to: .comment)
                return .continue
            }
        } while true
    }

    private mutating func doctype(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .beforeDOCTYPEName)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPEName)
                self.createDOCTYPE()
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.missingSpaceBeforeDOCTYPEName)
                self.emitError(.unexpectedNull)
                self.createDOCTYPE(with: "\u{FFFD}")
                self.go(to: .doctypeName)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.createDOCTYPE()
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?:
                self.emitError(.missingSpaceBeforeDOCTYPEName)
                self.createDOCTYPE(with: lowerASCII(c))
                self.go(to: .doctypeName)
                return .continue
            }
        } while true
    }

    private mutating func beforeDOCTYPEName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "\0":
                self.emitError(.unexpectedNull)
                self.createDOCTYPE(with: "\u{FFFD}")
                self.go(to: .doctypeName)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPEName)
                self.createDOCTYPE()
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.createDOCTYPE()
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?:
                self.createDOCTYPE(with: lowerASCII(c))
                self.go(to: .doctypeName)
                return .continue
            }
        } while true
    }

    private mutating func doctypeName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .afterDOCTYPEName)
                return .continue
            case ">":
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendDOCTYPEName("\u{FFFD}")
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?: self.appendDOCTYPEName(lowerASCII(c))
            }
        } while true
    }

    private mutating func afterDOCTYPEName(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            if self.starts(&input, with: "public") == true {
                self.go(to: .afterDOCTYPEPublicKeyword)
                return .continue
            } else if self.starts(&input, with: "system") == true {
                self.go(to: .afterDOCTYPESystemKeyword)
                return .continue
            } else {
                switch self.getChar(from: &input) {
                case "\t", "\n", "\u{0C}", " ": break
                case ">":
                    self.emitDOCTYPE()
                    self.go(to: .data)
                    return .continue
                case "\0":
                    self.emitError(.invalidCharSequence)
                    self.emitError(.unexpectedNull)
                    self.forceQuirks()
                    self.go(to: .bogusDOCTYPE)
                    return .continue
                case nil:
                    self.emitError(.eofInDOCTYPE)
                    self.forceQuirks()
                    self.emitDOCTYPE()
                    self.emitEOF()
                    return .suspend
                case _:
                    self.emitError(.invalidCharSequence)
                    self.forceQuirks()
                    self.go(to: .bogusDOCTYPE)
                    return .continue
                }
            }
        } while true
    }

    private mutating func afterDOCTYPEPublicKeyword(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .beforeDOCTYPEPublicID)
                return .continue
            case "\"":
                self.emitError(.missingSpaceAfterDOCTYPEPublicKeyword)
                self.clearPublicID()
                self.go(to: .doctypePublicIDDoubleQuoted)
                return .continue
            case "'":
                self.emitError(.missingSpaceAfterDOCTYPEPublicKeyword)
                self.clearPublicID()
                self.go(to: .doctypePublicIDSingleQuoted)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPEPublicID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPEPublicID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _:
                self.emitError(.missingQuoteBeforeDOCTYPEPublicID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func beforeDOCTYPEPublicID(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "\"":
                self.clearPublicID()
                self.go(to: .doctypePublicIDDoubleQuoted)
                return .continue
            case "'":
                self.clearPublicID()
                self.go(to: .doctypePublicIDSingleQuoted)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPEPublicID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPEPublicID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _:
                self.emitError(.missingQuoteBeforeDOCTYPEPublicID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func doctypePublicIDDoubleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\"":
                self.go(to: .afterDOCTYPEPublicID)
                return .continue
            case ">":
                self.emitError(.abruptDOCTYPEPublicID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendPublicID("\u{FFFD}")
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?: self.appendPublicID(c)
            }
        } while true
    }

    private mutating func doctypePublicIDSingleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "'":
                self.go(to: .afterDOCTYPEPublicID)
                return .continue
            case ">":
                self.emitError(.abruptDOCTYPEPublicID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendPublicID("\u{FFFD}")
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?: self.appendPublicID(c)
            }
        } while true
    }

    private mutating func afterDOCTYPEPublicID(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .betweenDOCTYPEPublicAndSystemIDs)
                return .continue
            case ">":
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\"":
                self.emitError(.missingSpaceBetweenDOCTYPEIDs)
                self.clearSystemID()
                self.go(to: .doctypeSystemIDDoubleQuoted)
                return .continue
            case "'":
                self.emitError(.missingSpaceBetweenDOCTYPEIDs)
                self.clearSystemID()
                self.go(to: .doctypeSystemIDSingleQuoted)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _?:
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func betweenDOCTYPEPublicAndSystemIDs(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case ">":
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\"":
                self.clearSystemID()
                self.go(to: .doctypeSystemIDDoubleQuoted)
                return .continue
            case "'":
                self.clearSystemID()
                self.go(to: .doctypeSystemIDSingleQuoted)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _?:
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func afterDOCTYPESystemKeyword(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ":
                self.go(to: .beforeDOCTYPESystemID)
                return .continue
            case "\"":
                self.emitError(.missingSpaceAfterDOCTYPESystemKeyword)
                self.clearSystemID()
                self.go(to: .doctypeSystemIDDoubleQuoted)
                return .continue
            case "'":
                self.emitError(.missingSpaceAfterDOCTYPESystemKeyword)
                self.clearSystemID()
                self.go(to: .doctypeSystemIDSingleQuoted)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPESystemID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _?:
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func beforeDOCTYPESystemID(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case "\"":
                self.clearSystemID()
                self.go(to: .doctypeSystemIDDoubleQuoted)
                return .continue
            case "'":
                self.clearSystemID()
                self.go(to: .doctypeSystemIDSingleQuoted)
                return .continue
            case ">":
                self.emitError(.missingDOCTYPESystemID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.emitError(.unexpectedNull)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _?:
                self.emitError(.missingQuoteBeforeDOCTYPESystemID)
                self.forceQuirks()
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func doctypeSystemIDDoubleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\"":
                self.go(to: .afterDOCTYPESystemID)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendSystemID("\u{FFFD}")
            case ">":
                self.emitError(.abruptDOCTYPESystemID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?: self.appendSystemID(c)
            }
        } while true
    }

    private mutating func doctypeSystemIDSingleQuoted(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "'":
                self.go(to: .afterDOCTYPESystemID)
                return .continue
            case "\0":
                self.emitError(.unexpectedNull)
                self.appendSystemID("\u{FFFD}")
            case ">":
                self.emitError(.abruptDOCTYPESystemID)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case let c?: self.appendSystemID(c)
            }
        } while true
    }

    private mutating func afterDOCTYPESystemID(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "\t", "\n", "\u{0C}", " ": break
            case ">":
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInDOCTYPE)
                self.forceQuirks()
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case "\0":
                self.emitError(.unexpectedCharAfterDOCTYPE)
                self.emitError(.unexpectedNull)
                self.go(to: .bogusDOCTYPE)
                return .continue
            case _?:
                self.emitError(.unexpectedCharAfterDOCTYPE)
                self.go(to: .bogusDOCTYPE)
                return .continue
            }
        } while true
    }

    private mutating func bogusDOCTYPE(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case ">":
                self.emitDOCTYPE()
                self.go(to: .data)
                return .continue
            case "\0": self.emitError(.unexpectedNull)
            case nil:
                self.emitDOCTYPE()
                self.emitEOF()
                return .suspend
            case _: break
            }
        } while true
    }

    private mutating func cdataSection(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "]":
                self.go(to: .cdataSectionBracket)
                return .continue
            case nil:
                self.emitError(.eofInCDATA)
                self.emitEOF()
                return .suspend
            case let c?: self.emit(c)
            }
        } while true
    }

    private mutating func cdataSectionBracket(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "]":
                self.go(to: .cdataSectionEnd)
                return .continue
            case nil:
                self.emitError(.eofInCDATA)
                self.emit("]")
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit("]")
                self.emit(c)
                self.go(to: .cdataSection)
                return .continue
            }
        } while true
    }

    private mutating func cdataSectionEnd(_ input: inout BufferQueue) -> ProcessResult {
        repeat {
            switch self.getChar(from: &input) {
            case "]": self.emit("]")
            case ">":
                self.go(to: .data)
                return .continue
            case nil:
                self.emitError(.eofInCDATA)
                self.emit("]")
                self.emitEOF()
                return .suspend
            case let c?:
                self.emit("]")
                self.emit(c)
                self.go(to: .cdataSection)
                return .continue
            }
        } while true
    }

    private mutating func pop(from input: inout BufferQueue, except s: consuming SmallCharSet) -> PopResult? {
        guard !self.emitsAllErrors, self.reconsumeChar == nil else {
            return self.getChar(from: &input).map(PopResult.known)
        }
        return switch input.pop(except: s) {
        case .known(let c): .known(self.preprocess(c, input: &input))
        case let other: other
        }
    }

    private mutating func preprocess(_ c: consuming Char, input: inout BufferQueue) -> Char {
        guard c != "\r" else {
            if input.peek() == "\n" { input.removeFirst() }
            return "\n"
        }
        if self.emitsAllErrors {
            switch c.value {
            // Swift's String cannot have surrogates
            // case 0xD800...0xDBFF, 0xDC00...0xDFFF:
            //     self.emitError(.surrogateInInput)
            case 0xFDD0...0xFDEF, 0xFFFE, 0xFFFF, 0x1FFFE, 0x1FFFF, 0x2FFFE, 0x2FFFF,
                0x3FFFE, 0x3FFFF, 0x4FFFE, 0x4FFFF, 0x5FFFE, 0x5FFFF, 0x6FFFE, 0x6FFFF,
                0x7FFFE, 0x7FFFF, 0x8FFFE, 0x8FFFF, 0x9FFFE, 0x9FFFF, 0xAFFFE, 0xAFFFF,
                0xBFFFE, 0xBFFFF, 0xCFFFE, 0xCFFFF, 0xDFFFE, 0xDFFFF, 0xEFFFE, 0xEFFFF,
                0xFFFFE, 0xFFFFF, 0x10FFFE, 0x10FFFF:
                self.emitError(.noncharacterInInput)
            case 0x01...0x08, 0x0B, 0x0E...0x1F, 0x7F...0x9F:
                self.emitError(.controlCharInInput)
            case _: break
            }
        }
        return c
    }

    private mutating func getChar(from input: inout BufferQueue) -> Char? {
        guard let reconsumeChar else {
            return input.popFirst().map { self.preprocess($0, input: &input) }
        }
        self.reconsumeChar = nil
        return reconsumeChar
    }

    private mutating func startsExact(_ input: inout BufferQueue, with pattern: consuming Str) -> Bool? {
        guard !input.buffers.isEmpty else { return nil }
        var bufIndex = 0
        var i = 0
        for pc in pattern {
            guard bufIndex < input.buffers.count else { return nil }
            let buf = input.buffers[bufIndex]
            let c = buf[buf.startIndex + i]
            guard c == pc else { return false }
            i += 1
            if buf.startIndex + i >= buf.endIndex {
                bufIndex += 1
                i = 0
            }
        }
        input.buffers.removeFirst(bufIndex)
        if !input.buffers.isEmpty {
            input.buffers[0].removeFirst(i)
        }
        return true
    }

    private mutating func starts(_ input: inout BufferQueue, with pattern: consuming Str) -> Bool? {
        guard !input.buffers.isEmpty else { return nil }
        var bufIndex = 0
        var i = 0
        for pc in pattern {
            guard bufIndex < input.buffers.count else { return nil }
            let buf = input.buffers[bufIndex]
            let c = buf[buf.startIndex + i]
            guard lowerASCII(c) == lowerASCII(pc) else { return false }
            i += 1
            if buf.startIndex + i >= buf.endIndex {
                bufIndex += 1
                i = 0
            }
        }
        input.buffers.removeFirst(bufIndex)
        if !input.buffers.isEmpty {
            input.buffers[0].removeFirst(i)
        }
        return true
    }

    @_transparent
    private mutating func go(to state: consuming State) {
        self.state = state
    }

    @_transparent
    private mutating func go(reconsume c: consuming Char, in state: consuming State) {
        self.reconsumeChar = c
        self.state = state
    }

    @_transparent
    private mutating func emit(_ c: consuming Char) {
        self.sink.process(.char(c))
    }

    @_disfavoredOverload
    @_transparent
    private mutating func emit(_ s: consuming StrSlice) {
        self.sink.process(.chars(s))
    }

    @_transparent
    private mutating func emit(_ token: consuming Token) {
        self.sink.process(token)
    }

    @_transparent
    private mutating func emitEOF() {
        self.sink.process(.eof)
    }

    @_transparent
    mutating func emitError(_ error: consuming ParseError) {
        self.sink.process(.error(error))
    }

    @_transparent
    private mutating func createTempBuffer(with c: consuming Char) {
        self.tempBuffer.removeAll(keepingCapacity: true)
        self.tempBuffer.append(c)
    }

    @_transparent
    private mutating func appendTempBuffer(_ c: consuming Char) {
        self.tempBuffer.append(c)
    }

    @_transparent
    private mutating func clearTempBuffer() {
        self.tempBuffer.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func emitTempBuffer() {
        self.emit(ArraySlice(self.tempBuffer))
        self.tempBuffer.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func createComment(with c: consuming Char) {
        self.currentComment.removeAll(keepingCapacity: true)
        self.currentComment.append(c)
    }

    @_disfavoredOverload
    @_transparent
    private mutating func createComment(with s: consuming Str) {
        self.currentComment = s
    }

    @_transparent
    private mutating func appendComment(_ c: consuming Char) {
        self.currentComment.append(c)
    }

    @_disfavoredOverload
    @_transparent
    private mutating func appendComment(_ s: consuming Str) {
        self.currentComment += s
    }

    @_transparent
    private mutating func clearComment() {
        self.currentComment.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func emitComment() {
        self.sink.process(.comment(self.currentComment))
    }

    @_transparent
    private mutating func createStartTag(with c: consuming Char) {
        self.currentTagName.removeAll(keepingCapacity: true)
        self.currentTagName.append(c)
        self.currentTagKind = .start
        self.currentAttrs.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func createEndTag(with c: consuming Char) {
        self.currentTagName.removeAll(keepingCapacity: true)
        self.currentTagName.append(c)
        self.currentTagKind = .end
        self.currentAttrs.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func appendTagName(_ c: consuming Char) {
        self.currentTagName.append(c)
    }

    @_transparent
    private mutating func createAttr(with c: consuming Char) {
        self.pushAttr()
        self.currentAttrName.append(c)
    }

    @_transparent
    private mutating func appendAttrName(_ c: consuming Char) {
        self.currentAttrName.append(c)
    }

    @_transparent
    private mutating func appendAttrValue(_ c: consuming Char) {
        self.currentAttrValue.append(c)
    }

    @_disfavoredOverload
    @_transparent
    private mutating func appendAttrValue(_ s: consuming StrSlice) {
        self.currentAttrValue += s
    }

    @_transparent
    private mutating func pushAttr() {
        guard !self.currentAttrName.isEmpty else { return }
        if self.currentAttrs.keys.contains(self.currentAttrName) {
            self.emitError(.duplicateAttr)
        } else {
            self.currentAttrs[self.currentAttrName] = self.currentAttrValue
        }
        self.currentAttrName.removeAll(keepingCapacity: true)
        self.currentAttrValue.removeAll(keepingCapacity: true)
    }

    @_transparent
    private mutating func emitTag(selfClosing: Bool = false) {
        self.pushAttr()

        let name = self.currentTagName
        let attrs = self.currentAttrs

        switch self.currentTagKind {
        case .start:
            self.lastStartTagName = name
            self.sink.process(.tag(Tag(name: name, kind: .start, attrs: attrs, selfClosing: selfClosing)))
        case .end:
            if !attrs.isEmpty { self.emitError(.endTagWithAttrs) }
            if selfClosing { self.emitError(.endTagWithTrailingSolidus) }
            self.sink.process(.tag(Tag(name: name, kind: .end, attrs: [:], selfClosing: false)))
        }
    }

    @_transparent
    private mutating func createDOCTYPE() {
        self.currentDOCTYPE = .init()
    }

    @_transparent
    private mutating func createDOCTYPE(with c: consuming Char) {
        self.currentDOCTYPE = .init(name: .init(c))
    }

    @_transparent
    private mutating func appendDOCTYPEName(_ c: consuming Char) {
        switch self.currentDOCTYPE.name {
        case .some: self.currentDOCTYPE.name?.append(c)
        case .none: self.currentDOCTYPE.name = .init(c)
        }
    }

    @_transparent
    private mutating func appendPublicID(_ c: consuming Char) {
        switch self.currentDOCTYPE.publicID {
        case .some: self.currentDOCTYPE.publicID?.append(c)
        case .none: self.currentDOCTYPE.publicID = .init(c)
        }
    }

    @_transparent
    private mutating func clearPublicID() {
        switch self.currentDOCTYPE.publicID {
        case .some: self.currentDOCTYPE.publicID?.removeAll(keepingCapacity: true)
        case .none: self.currentDOCTYPE.publicID = ""
        }
    }

    @_transparent
    private mutating func appendSystemID(_ c: consuming Char) {
        switch self.currentDOCTYPE.systemID {
        case .some: self.currentDOCTYPE.systemID?.append(c)
        case .none: self.currentDOCTYPE.systemID = .init(c)
        }
    }

    @_transparent
    private mutating func clearSystemID() {
        switch self.currentDOCTYPE.systemID {
        case .some: self.currentDOCTYPE.systemID?.removeAll(keepingCapacity: true)
        case .none: self.currentDOCTYPE.systemID = ""
        }
    }

    @_transparent
    private mutating func forceQuirks() {
        self.currentDOCTYPE.forceQuirks = true
    }

    @_transparent
    private mutating func emitDOCTYPE() {
        self.sink.process(.doctype(self.currentDOCTYPE.clone()))
    }

    @_transparent
    private mutating func consumeCharRef(input: inout BufferQueue) {
        var charRefTokenizer = CharRefTokenizer(inAttr: false)
        repeat {
            switch charRefTokenizer.step(tokenizer: &self, input: &input) {
            case .continue: continue
            case .doneChars(let c1, let c2):
                self.emit(c1)
                self.emit(c2)
            case .doneChar(let c): self.emit(c)
            }
            break
        } while true
    }

    @_transparent
    private mutating func consumeCharRefInAttr(input: inout BufferQueue) {
        var charRefTokenizer = CharRefTokenizer(inAttr: true)
        repeat {
            switch charRefTokenizer.step(tokenizer: &self, input: &input) {
            case .continue: continue
            case .doneChars(let c1, let c2):
                self.appendAttrValue(c1)
                self.appendAttrValue(c2)
            case .doneChar(let c): self.appendAttrValue(c)
            }
            break
        } while true
    }
}

extension Tokenizer: Sendable where Sink: Sendable {}
