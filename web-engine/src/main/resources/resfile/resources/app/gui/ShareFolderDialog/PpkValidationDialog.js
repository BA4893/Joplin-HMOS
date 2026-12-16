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
const React = __importStar(require("react"));
const Dialog_1 = __importDefault(require("@joplin/lib/components/Dialog"));
const locale_1 = require("@joplin/lib/locale");
const react_1 = require("react");
const useAsyncEffect_1 = __importDefault(require("@joplin/lib/hooks/useAsyncEffect"));
const ShareService_1 = __importStar(require("@joplin/lib/services/share/ShareService"));
const shim_1 = __importDefault(require("@joplin/lib/shim"));
const DialogButtonRow_1 = __importDefault(require("../DialogButtonRow"));
const react_redux_1 = require("react-redux");
const CopyableCode_1 = __importDefault(require("../CopyableCode"));
const ppk_1 = require("@joplin/lib/services/e2ee/ppk/ppk");
const Logger_1 = __importDefault(require("@joplin/utils/Logger"));
const logger = Logger_1.default.create('PpkValidationDialog');
const openShareE2eeHelp = () => {
    void shim_1.default.openUrl('https://joplinapp.org/help/apps/share_notebook#what-is-the-end-to-end-encryption-connection-security-check');
};
const PpkValidationDialog = props => {
    const [loading, setLoading] = (0, react_1.useState)(false);
    const [error, setError] = (0, react_1.useState)('');
    const [publicKey, setPublicKey] = (0, react_1.useState)(null);
    const [publicKeyFingerprint, setPublicKeyFingerprint] = (0, react_1.useState)('');
    const [keyStatus, setKeyStatus] = (0, react_1.useState)(ShareService_1.PublicKeyStatus.Unknown);
    const themeId = (0, react_redux_1.useSelector)((state) => state.settings.theme);
    const propsRef = (0, react_1.useRef)(props);
    propsRef.current = props;
    (0, useAsyncEffect_1.default)(async (event) => {
        setError('');
        setPublicKey(null);
        setPublicKeyFingerprint('');
        setKeyStatus(ShareService_1.PublicKeyStatus.Unknown);
        setLoading(true);
        try {
            const publicKey = await propsRef.current.onGetPublicKey(props.recipientEmail);
            if (event.cancelled)
                return;
            if (!publicKey) {
                setPublicKeyFingerprint('');
                setError((0, locale_1._)('No public key. Please ask "%s" to enable encryption in settings > encryption.', props.recipientEmail));
            }
            else {
                const status = await ShareService_1.default.instance().publicKeyStatus(props.recipientEmail, publicKey);
                const hash = await (0, ppk_1.ppkPublicKeyFingerprint)(publicKey);
                if (event.cancelled)
                    return;
                setPublicKey(publicKey);
                setPublicKeyFingerprint((0, ppk_1.formatPublicKeyFingerprint)(hash));
                setKeyStatus(status);
                propsRef.current.onFingerprintShown(props.recipientEmail, publicKey);
            }
        }
        catch (error) {
            logger.warn('Failed to fetch public key', error);
            if (!event.cancelled) {
                setError((0, locale_1._)('Failed to fetch public key: %s', String(error)));
            }
        }
        finally {
            if (!event.cancelled) {
                setLoading(false);
            }
        }
    }, [props.recipientEmail]);
    const onButtonClick = (0, react_1.useCallback)(async (event) => {
        if (event.buttonName === 'ok' && publicKey) {
            try {
                await ShareService_1.default.instance().markPublicKeyAsConfirmed(props.recipientEmail, publicKey);
                propsRef.current.onFingerprintConfirmed(props.recipientEmail, publicKey);
            }
            catch (error) {
                logger.warn('Failed to mark public key as confirmed', error);
                setError((0, locale_1._)('Failed to save confirmation: %s', String(error)));
                return;
            }
        }
        propsRef.current.onDismiss();
    }, [publicKey, props.recipientEmail]);
    const publicKeyDisplay = !!publicKeyFingerprint && React.createElement(CopyableCode_1.default, { className: 'fingerprint', content: publicKeyFingerprint });
    const loadingTitle = (0, locale_1._)('Loading...');
    return React.createElement(Dialog_1.default, { onCancel: props.onDismiss, contentClassName: 'ppk-validation-dialog' },
        React.createElement("h1", null, (0, locale_1._)('Check connection security')),
        React.createElement("p", null, (0, locale_1._)('For added security, check that this public key fingerprint matches what\'s shown in the recipient\'s app (in settings > encryption):')),
        error ? React.createElement("p", { className: 'callout-box -warning' }, error) : null,
        loading ? React.createElement("div", { className: 'loading loading-animation', role: 'img', "aria-label": loadingTitle, title: loadingTitle }) : publicKeyDisplay,
        React.createElement("p", null,
            (0, locale_1._)('If the fingerprint doesn\'t match what\'s shown in the recipient\'s settings, do not add them as a share recipient.'),
            ' ',
            (0, locale_1._)('Viewing a public key fingerprint requires a recent version of Joplin.'),
            ' ',
            React.createElement("button", { role: 'link', className: 'link-button', onClick: openShareE2eeHelp }, (0, locale_1._)('Learn more'))),
        keyStatus === ShareService_1.PublicKeyStatus.Confirmed && React.createElement("p", null,
            React.createElement("strong", null, (0, locale_1._)('Fingerprint confirmed:')),
            ' ',
            (0, locale_1._)('You confirmed on this device that this fingerprint matches what\'s shown in %s\'s app.', props.recipientEmail)),
        keyStatus === ShareService_1.PublicKeyStatus.Seen && React.createElement("p", null,
            React.createElement("strong", null, (0, locale_1._)('Same key as last share:')),
            ' ',
            (0, locale_1._)('The public key fingerprint matches the last share invitation sent to "%s" from this device.', props.recipientEmail)),
        keyStatus === ShareService_1.PublicKeyStatus.Changed && React.createElement("p", { className: 'callout-box -warning' },
            React.createElement("strong", null, (0, locale_1._)('This key has changed:')),
            ' ',
            (0, locale_1._)('This device remembers a different key for "%s".', props.recipientEmail),
            React.createElement("br", null),
            React.createElement("br", null),
            (0, locale_1._)('This is expected if the recipient recently updated Joplin or regenerated the key pair. Otherwise, someone else may be trying to receive the invitation.'),
            ' ',
            (0, locale_1._)('Check the fingerprint before sharing.')),
        React.createElement(DialogButtonRow_1.default, { themeId: themeId, cancelButtonLabel: (0, locale_1._)('Done'), okButtonShow: !!publicKey && keyStatus !== ShareService_1.PublicKeyStatus.Confirmed, okButtonLabel: (0, locale_1._)('Fingerprints match'), onClick: onButtonClick }));
};
exports.default = PpkValidationDialog;
//# sourceMappingURL=PpkValidationDialog.js.map