import RTCRtpEncodingParameters, { RTCRtpEncodingParametersInit } from './RTCRtpEncodingParameters';
import RTCRtpParameters, { RTCRtpParametersInit } from './RTCRtpParameters';
import { deepClone } from './RTCUtil';

type DegradationPreferenceType = 'maintain-framerate'
    | 'maintain-resolution'
    | 'balanced'
    | 'disabled'
    | 'maintain-framerate-and-resolution'


/**
 * Class to convert degradation preference format. Native has a format such as
 * MAINTAIN_FRAMERATE whereas the web APIs expect maintain-framerate
 */
class DegradationPreference {
    static fromNative(nativeFormat: string): DegradationPreferenceType {
        const stringFormat = nativeFormat.toLowerCase().replace('_', '-');

        return stringFormat as DegradationPreferenceType;
    }

    static toNative(format: DegradationPreferenceType): string {
        return format.toUpperCase().replace('-', '_');
    }
}

/**
 * How a video sender decides how much forward error correction (FEC) to send.
 * Mirrors `webrtc::RtpFecProtection::Mode`.
 *
 * - `adaptive`: derived from the observed loss and RTT; the behavior when no
 *   protection is set.
 * - `fixed`: `protectionFactor` regardless of loss and RTT.
 * - `minimum`: adaptive, but never below `protectionFactor`.
 * - `disabled`: no FEC packets even though FEC was negotiated.
 */
export type RTCFecProtectionMode = 'adaptive' | 'fixed' | 'minimum' | 'disabled';

/**
 * Non-standard, sender-wide FEC protection policy for a video sender.
 *
 * Only takes effect when FEC was negotiated, e.g. FlexFEC after the
 * `WebRTC-FlexFEC-03` and `WebRTC-FlexFEC-03-Advertised` field trials are set.
 * Setting it on an audio sender makes `setParameters` fail.
 */
export interface RTCRtpFecProtection {
    mode: RTCFecProtectionMode;

    /**
     * FEC packets relative to media packets, in [0.0, 1.0]. Used by `fixed`
     * and `minimum`. The rate is a request, not a cap: FEC packets are rounded
     * to whole packets per block, with at least one for any nonzero factor.
     */
    protectionFactor: number;

    /** Protection factor for key frames; `protectionFactor` when omitted. */
    keyFrameProtectionFactor?: number;

    /** Maximum number of frames covered by one FEC block, in [1, 6]. */
    maxFecFrames?: number;
}

export interface RTCRtpSendParametersInit extends RTCRtpParametersInit {
    transactionId: string;
    encodings: RTCRtpEncodingParametersInit[];
    degradationPreference?: string;
    fecProtection?: RTCRtpFecProtection | null;
}

export default class RTCRtpSendParameters extends RTCRtpParameters {
    readonly transactionId: string;
    encodings: (RTCRtpEncodingParameters | RTCRtpEncodingParametersInit)[];
    degradationPreference: DegradationPreferenceType | null;

    /**
     * Non-standard FEC protection policy; `null` when none is set. Assigning
     * `null` and calling `setParameters` restores the adaptive default.
     */
    fecProtection: RTCRtpFecProtection | null;

    constructor(init: RTCRtpSendParametersInit) {
        super(init);

        this.transactionId = init.transactionId;
        this.encodings = [];
        this.degradationPreference = init.degradationPreference ?
            DegradationPreference.fromNative(init.degradationPreference) : null;
        this.fecProtection = init.fecProtection ? { ...init.fecProtection } : null;

        for (const enc of init.encodings) {
            this.encodings.push(new RTCRtpEncodingParameters(enc));
        }
    }

    toJSON() {
        const obj = super.toJSON();

        obj['transactionId'] = this.transactionId;
        obj['encodings'] = this.encodings.map(e => deepClone(e));

        if (this.degradationPreference !== null) {
            obj['degradationPreference'] = DegradationPreference.toNative(this.degradationPreference);
        }

        // Always sent, so that null clears a previously set policy.
        obj['fecProtection'] = this.fecProtection ? deepClone(this.fecProtection) : null;

        return obj;
    }
}
