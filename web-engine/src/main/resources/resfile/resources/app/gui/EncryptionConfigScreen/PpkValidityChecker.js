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
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const locale_1 = require("@joplin/lib/locale");
const React = __importStar(require("react"));
const usePpkValidityChecker_1 = __importDefault(require("@joplin/lib/components/shared/config/e2ee/usePpkValidityChecker"));
const usePublicKeyFingerprint_1 = __importDefault(require("@joplin/lib/components/shared/config/e2ee/usePublicKeyFingerprint"));
const react_redux_1 = require("react-redux");
const isJoplinServerVariant_1 = __importDefault(require("@joplin/lib/models/utils/isJoplinServerVariant"));
const CopyableCode_1 = __importDefault(require("../CopyableCode"));
const PpkValidityChecker = props => {
    const invalidPpk = (0, react_redux_1.useSelector)((state) => state.mustFixPpk);
    const dispatch = (0, react_redux_1.useDispatch)();
    const { valid, message, onResetPpk, onShowInvalidPpkHelp, resetting } = (0, usePpkValidityChecker_1.default)(Object.assign(Object.assign({}, props), { invalidPpk, dispatch }));
    const fingerprint = (0, usePublicKeyFingerprint_1.default)(props.ppk);
    const supportsSharing = (0, react_redux_1.useSelector)((state) => (0, isJoplinServerVariant_1.default)(state.settings['sync.target']));
    const localStateMessageComponent = !!message && (React.createElement("p", null,
        message,
        ' ',
        React.createElement("button", { className: 'link-button', onClick: onShowInvalidPpkHelp }, (0, locale_1._)('Help')),
        ' / ',
        React.createElement("button", { className: 'link-button', onClick: onResetPpk, disabled: resetting }, (0, locale_1._)('Regenerate key pair'))));
    const publicKeyFingerprintComponent = !!valid && !!supportsSharing && !!fingerprint && (React.createElement("div", null,
        React.createElement("strong", null, (0, locale_1._)('Public key fingerprint:')),
        React.createElement(CopyableCode_1.default, { content: fingerprint })));
    return (localStateMessageComponent || publicKeyFingerprintComponent) ? React.createElement("div", { className: 'section' },
        React.createElement("h2", null, (0, locale_1._)('Public-private key pair')),
        localStateMessageComponent,
        publicKeyFingerprintComponent,
        React.createElement("p", null, (0, locale_1._)('Public-private key pairs are used when sending and receiving share invitations.'))) : null;
};
exports.default = PpkValidityChecker;
//# sourceMappingURL=PpkValidityChecker.js.map