"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const locale_1 = require("@joplin/lib/locale");
const time_1 = require("@joplin/utils/time");
const React = __importStar(require("react"));
const react_1 = require("react");
const CopyableCode = props => {
    var _a;
    const [showCopiedFeedback, setShowCopiedFeedback] = (0, react_1.useState)(false);
    const clipboardIcon = showCopiedFeedback ? 'fas fa-check' : 'far fa-copy';
    const copyLabel = showCopiedFeedback ? (0, locale_1._)('Copied to clipboard') : (0, locale_1._)('Copy');
    const onCopy = (0, react_1.useCallback)(async () => {
        await navigator.clipboard.writeText(props.content);
        setShowCopiedFeedback(true);
        await (0, time_1.msleep)(time_1.Second * 0.5);
        setShowCopiedFeedback(false);
    }, [props.content]);
    return React.createElement("div", { className: `copyable-code ${(_a = props.className) !== null && _a !== void 0 ? _a : ''}` },
        React.createElement("button", { className: 'copy', title: copyLabel, onClick: onCopy },
            React.createElement("i", { className: clipboardIcon, role: 'img', "aria-label": copyLabel })),
        React.createElement("pre", { className: 'content' }, props.content));
};
exports.default = CopyableCode;
//# sourceMappingURL=CopyableCode.js.map