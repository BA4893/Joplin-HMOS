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
const react_1 = require("react");
const useAsyncEffect_1 = __importDefault(require("@joplin/lib/hooks/useAsyncEffect"));
const ShareService_1 = __importStar(require("@joplin/lib/services/share/ShareService"));
const time_1 = require("@joplin/utils/time");
const Logger_1 = __importDefault(require("@joplin/utils/Logger"));
const logger = Logger_1.default.create('PpkWarningIcon');
const PpkWarningIcon = props => {
    const status = usePpkStatus({ email: props.recipientEmail, onGetPublicKey: props.onGetPublicKey, refreshCounter: props.refreshCounter });
    let icon = { name: 'fas fa-question-circle', label: (0, locale_1._)('Verify public key') };
    if (status === ShareService_1.PublicKeyStatus.Confirmed) {
        icon = { name: 'fas fa-check', label: (0, locale_1._)('Fingerprint confirmed') };
    }
    else if (status === ShareService_1.PublicKeyStatus.Seen) {
        icon = { name: '', label: (0, locale_1._)('Same key as last share') };
    }
    else if (status === ShareService_1.PublicKeyStatus.Changed) {
        icon = { name: 'fas fa-exclamation-triangle', label: (0, locale_1._)('Key changed. Click to re-verify') };
    }
    const buttonTitle = icon.label;
    const iconComponent = React.createElement("span", { className: 'ppk-warning-icon' },
        React.createElement("i", { className: 'fas fa-key', role: 'img', "aria-label": buttonTitle }),
        !!icon.name && React.createElement("sub", { className: 'overlay' },
            React.createElement("i", { className: icon.name, "aria-hidden": true })));
    const hasEmail = props.recipientEmail.includes('@');
    return React.createElement("button", { disabled: !hasEmail, onClick: props.onShowPpkValidationDialog, className: 'link-button', title: buttonTitle }, iconComponent);
};
exports.default = PpkWarningIcon;
// Only fetches the key when there's an earlier key to compare against, to avoid a server request for every typed email.
const getPpkStatus = async (email, loadPublicKey) => {
    if (!await ShareService_1.default.instance().hasPreviousPublicKey(email)) {
        return ShareService_1.PublicKeyStatus.Unknown;
    }
    return ShareService_1.default.instance().publicKeyStatus(email, await loadPublicKey(email));
};
const usePpkStatus = (props) => {
    const [status, setStatus] = (0, react_1.useState)(ShareService_1.PublicKeyStatus.Unknown);
    const propsRef = (0, react_1.useRef)(props);
    propsRef.current = props;
    const email = props.email;
    (0, useAsyncEffect_1.default)(async (event) => {
        setStatus(ShareService_1.PublicKeyStatus.Unknown);
        try {
            const debounceEffect = () => (0, time_1.msleep)(100);
            await debounceEffect();
            if (event.cancelled)
                return;
            const newStatus = await getPpkStatus(email, propsRef.current.onGetPublicKey);
            if (event.cancelled)
                return;
            setStatus(newStatus);
        }
        catch (error) {
            logger.warn('Failed to update ppk icon', error);
            if (!event.cancelled) {
                setStatus(ShareService_1.PublicKeyStatus.Unknown);
            }
        }
    }, [email, props.refreshCounter]);
    return status;
};
//# sourceMappingURL=PpkWarningIcon.js.map