#import "LKRNSerializeUtils.h"

@implementation LKRNSerializeUtils
+ (NSDictionary *)transceiverToJSONWithPeerConnectionId:(NSNumber *)id
                                            transceiver:(LKRTCRtpTransceiver *_Nonnull)transceiver {
    NSMutableDictionary *result = [NSMutableDictionary new];

    result[@"id"] = transceiver.sender.senderId;
    result[@"peerConnectionId"] = id;
    result[@"mid"] = transceiver.mid;
    result[@"direction"] = [LKRNSerializeUtils serializeDirection:transceiver.direction];

    LKRTCRtpTransceiverDirection currentDirection;
    if ([transceiver currentDirection:&currentDirection]) {
        result[@"currentDirection"] = [LKRNSerializeUtils serializeDirection:currentDirection];
    }

    result[@"isStopped"] = [NSNumber numberWithBool:transceiver.isStopped];
    result[@"receiver"] = [LKRNSerializeUtils receiverToJSONWithPeerConnectionId:id receiver:transceiver.receiver];
    result[@"sender"] = [LKRNSerializeUtils senderToJSONWithPeerConnectionId:id sender:transceiver.sender];

    return result;
}

+ (NSMutableArray *)constructTransceiversInfoArrayWithPeerConnection:(LKRTCPeerConnection *)peerConnection {
    NSMutableArray *transceiverUpdates = [NSMutableArray new];

    for (LKRTCRtpTransceiver *transceiver in peerConnection.transceivers) {
        NSMutableDictionary *transceiverUpdate = [NSMutableDictionary new];

        LKRTCRtpTransceiverDirection currentDirection;
        BOOL hasCurrentDirection = [transceiver currentDirection:&currentDirection];
        if (hasCurrentDirection) {
            NSString *currentDirectionSerialized = [LKRNSerializeUtils serializeDirection:currentDirection];
            transceiverUpdate[@"currentDirection"] = currentDirectionSerialized;
        }

        transceiverUpdate[@"transceiverId"] = transceiver.sender.senderId;
        transceiverUpdate[@"mid"] = transceiver.mid;
        transceiverUpdate[@"isStopped"] = [NSNumber numberWithBool:transceiver.isStopped];
        transceiverUpdate[@"senderRtpParameters"] = [LKRNSerializeUtils parametersToJSON:transceiver.sender.parameters];
        transceiverUpdate[@"receiverRtpParameters"] =
            [LKRNSerializeUtils parametersToJSON:transceiver.receiver.parameters];

        [transceiverUpdates addObject:transceiverUpdate];
    }

    return transceiverUpdates;
}

+ (NSDictionary *)senderToJSONWithPeerConnectionId:(NSNumber *)id sender:(LKRTCRtpSender *)sender {
    NSMutableDictionary *senderDictionary = [NSMutableDictionary new];
    senderDictionary[@"id"] = sender.senderId;
    senderDictionary[@"peerConnectionId"] = id;

    if (sender.track) {
        senderDictionary[@"track"] = [LKRNSerializeUtils trackToJSONWithPeerConnectionId:id track:sender.track];
    }

    senderDictionary[@"rtpParameters"] = [LKRNSerializeUtils parametersToJSON:sender.parameters];

    return senderDictionary;
}

+ (NSDictionary *)receiverToJSONWithPeerConnectionId:(NSNumber *)id receiver:(LKRTCRtpReceiver *)receiver {
    NSMutableDictionary *receiverDictionary = [NSMutableDictionary new];
    receiverDictionary[@"id"] = receiver.receiverId;
    receiverDictionary[@"peerConnectionId"] = id;

    if (receiver.track) {
        receiverDictionary[@"track"] = [LKRNSerializeUtils trackToJSONWithPeerConnectionId:id track:receiver.track];
    }

    receiverDictionary[@"rtpParameters"] = [LKRNSerializeUtils parametersToJSON:receiver.parameters];

    return receiverDictionary;
}

+ (NSDictionary *)parametersToJSON:(LKRTCRtpParameters *)params {
    NSMutableDictionary *paramsDictionary = [NSMutableDictionary new];

    NSMutableDictionary *rtcpDictionary = [NSMutableDictionary new];
    rtcpDictionary[@"cname"] = params.rtcp.cname;
    rtcpDictionary[@"reducedSize"] = [NSNumber numberWithBool:params.rtcp.isReducedSize];

    NSMutableArray *headerExtensions = [NSMutableArray new];

    for (LKRTCRtpHeaderExtension *extension in params.headerExtensions) {
        NSMutableDictionary *extensionDictionary = [NSMutableDictionary new];
        extensionDictionary[@"id"] = [NSNumber numberWithInt:extension.id];
        extensionDictionary[@"uri"] = extension.uri;
        extensionDictionary[@"encrypted"] = [NSNumber numberWithBool:extension.isEncrypted];

        [headerExtensions addObject:extensionDictionary];
    }

    NSMutableArray *encodings = [NSMutableArray new];

    for (LKRTCRtpEncodingParameters *encoding in params.encodings) {
        NSMutableDictionary *encodingDictionary = [NSMutableDictionary new];

        encodingDictionary[@"active"] = [NSNumber numberWithBool:encoding.isActive];

        if (encoding.rid) {
            encodingDictionary[@"rid"] = encoding.rid;
        }
        if (encoding.maxBitrateBps) {
            encodingDictionary[@"maxBitrate"] = encoding.maxBitrateBps;
        }
        if (encoding.minBitrateBps) {
            encodingDictionary[@"minBitrate"] = encoding.minBitrateBps;
        }
        if (encoding.maxFramerate) {
            encodingDictionary[@"maxFramerate"] = encoding.maxFramerate;
        }
        if (encoding.scaleResolutionDownBy) {
            encodingDictionary[@"scaleResolutionDownBy"] = encoding.scaleResolutionDownBy;
        }

        [encodings addObject:encodingDictionary];
    }

    NSMutableArray *codecs = [NSMutableArray new];

    for (LKRTCRtpCodecParameters *codec in params.codecs) {
        NSMutableDictionary *codecDictionary = [NSMutableDictionary new];

        codecDictionary[@"payloadType"] = [NSNumber numberWithInt:codec.payloadType];
        codecDictionary[@"mimeType"] = codec.name;
        codecDictionary[@"clockRate"] = codec.clockRate;

        if (codec.numChannels) {
            codecDictionary[@"channels"] = codec.numChannels;
        }

        if (codec.parameters.count) {
            codecDictionary[@"sdpFmtpLine"] = [self serializeSdpParameters:codec.parameters];
        }

        [codecs addObject:codecDictionary];
    }

    paramsDictionary[@"transactionId"] = params.transactionId;
    paramsDictionary[@"rtcp"] = rtcpDictionary;
    paramsDictionary[@"headerExtensions"] = headerExtensions;
    paramsDictionary[@"encodings"] = encodings;
    paramsDictionary[@"codecs"] = codecs;

    if (params.degradationPreference) {
        paramsDictionary[@"degradationPreference"] = params.degradationPreference;
    }

    if (params.fecProtection) {
        paramsDictionary[@"fecProtection"] = [self fecProtectionToJSON:params.fecProtection];
    }

    return paramsDictionary;
}

+ (NSDictionary *)fecProtectionToJSON:(LKRTCRtpFecProtection *)fecProtection {
    NSString *mode;
    switch (fecProtection.mode) {
        case LKRTCRtpFecProtectionModeAdaptive:
            mode = @"adaptive";
            break;
        case LKRTCRtpFecProtectionModeFixed:
            mode = @"fixed";
            break;
        case LKRTCRtpFecProtectionModeMinimum:
            mode = @"minimum";
            break;
        case LKRTCRtpFecProtectionModeDisabled:
            mode = @"disabled";
            break;
    }

    NSMutableDictionary *json = [NSMutableDictionary new];
    json[@"mode"] = mode;
    json[@"protectionFactor"] = @(fecProtection.protectionFactor);
    if (fecProtection.keyFrameProtectionFactor) {
        json[@"keyFrameProtectionFactor"] = fecProtection.keyFrameProtectionFactor;
    }
    if (fecProtection.maxFecFrames) {
        json[@"maxFecFrames"] = fecProtection.maxFecFrames;
    }
    return json;
}

+ (LKRTCRtpFecProtection *)fecProtectionFromJSON:(NSDictionary *)json {
    LKRTCRtpFecProtection *fecProtection = [[LKRTCRtpFecProtection alloc] init];

    NSString *mode = json[@"mode"];
    if ([mode isEqualToString:@"adaptive"]) {
        fecProtection.mode = LKRTCRtpFecProtectionModeAdaptive;
    } else if ([mode isEqualToString:@"fixed"]) {
        fecProtection.mode = LKRTCRtpFecProtectionModeFixed;
    } else if ([mode isEqualToString:@"minimum"]) {
        fecProtection.mode = LKRTCRtpFecProtectionModeMinimum;
    } else if ([mode isEqualToString:@"disabled"]) {
        fecProtection.mode = LKRTCRtpFecProtectionModeDisabled;
    } else {
        return nil;
    }

    NSNumber *protectionFactor = json[@"protectionFactor"];
    if ([protectionFactor isKindOfClass:[NSNumber class]]) {
        fecProtection.protectionFactor = protectionFactor.doubleValue;
    }
    NSNumber *keyFrameProtectionFactor = json[@"keyFrameProtectionFactor"];
    if ([keyFrameProtectionFactor isKindOfClass:[NSNumber class]]) {
        fecProtection.keyFrameProtectionFactor = keyFrameProtectionFactor;
    }
    NSNumber *maxFecFrames = json[@"maxFecFrames"];
    if ([maxFecFrames isKindOfClass:[NSNumber class]]) {
        fecProtection.maxFecFrames = maxFecFrames;
    }
    return fecProtection;
}

+ (NSDictionary *)trackToJSONWithPeerConnectionId:(NSNumber *)id track:(LKRTCMediaStreamTrack *)track {
    NSString *readyState;
    switch (track.readyState) {
        case LKRTCMediaStreamTrackStateLive:
            readyState = @"live";
            break;
        case LKRTCMediaStreamTrackStateEnded:
            readyState = @"ended";
            break;
    }

    return @{
        @"id" : track.trackId,
        @"peerConnectionId" : id,
        @"kind" : track.kind,
        @"enabled" : [NSNumber numberWithBool:track.isEnabled],
        @"readyState" : readyState,
        @"remote" : [NSNumber numberWithBool:YES],
    };
}

+ (NSDictionary *)capabilitiesToJSON:(LKRTCRtpCapabilities *)capabilities {
    NSMutableArray *codecs = [NSMutableArray new];

    for (LKRTCRtpCodecCapability *codec in capabilities.codecs) {
        [codecs addObject:[self codecCapabilityToJSON:codec]];
    }

    return @{@"codecs" : codecs};
}

+ (NSDictionary *)codecCapabilityToJSON:(LKRTCRtpCodecCapability *)codec {
    NSMutableDictionary *codecDictionary = [NSMutableDictionary new];

    codecDictionary[@"payloadType"] = codec.preferredPayloadType;
    codecDictionary[@"mimeType"] = codec.mimeType;
    codecDictionary[@"clockRate"] = codec.clockRate;

    if (codec.numChannels) {
        codecDictionary[@"channels"] = codec.numChannels;
    }

    if (codec.parameters.count) {
        codecDictionary[@"sdpFmtpLine"] = [self serializeSdpParameters:codec.parameters];
    }

    return codecDictionary;
}

+ (NSString *)serializeSdpParameters:(NSDictionary *)parameters {
    if (parameters == nil || parameters.count == 0) {
        return nil;
    }

    NSMutableArray *parts = [NSMutableArray arrayWithCapacity:parameters.count];
    [parameters enumerateKeysAndObjectsUsingBlock:^(id _Nonnull key, id _Nonnull value, BOOL *_Nonnull stop) {
        [parts addObject:[NSString stringWithFormat:@"%@=%@", key, value]];
    }];

    return [parts componentsJoinedByString:@";"];
}

+ (NSString *)serializeDirection:(LKRTCRtpTransceiverDirection)direction {
    if (direction == LKRTCRtpTransceiverDirectionInactive) {
        return @"inactive";
    } else if (direction == LKRTCRtpTransceiverDirectionRecvOnly) {
        return @"recvonly";
    } else if (direction == LKRTCRtpTransceiverDirectionSendOnly) {
        return @"sendonly";
    } else if (direction == LKRTCRtpTransceiverDirectionSendRecv) {
        return @"sendrecv";
    } else if (direction == LKRTCRtpTransceiverDirectionStopped) {
        return @"stopped";
    }
    return nil;
}

+ (LKRTCRtpTransceiverDirection)parseDirection:(NSString *)direction {
    if ([direction isEqual:@"inactive"]) {
        return LKRTCRtpTransceiverDirectionInactive;
    } else if ([direction isEqual:@"recvonly"]) {
        return LKRTCRtpTransceiverDirectionRecvOnly;
    } else if ([direction isEqual:@"sendonly"]) {
        return LKRTCRtpTransceiverDirectionSendOnly;
    } else if ([direction isEqual:@"sendrecv"]) {
        return LKRTCRtpTransceiverDirectionSendRecv;
    } else if ([direction isEqual:@"stopped"]) {
        return LKRTCRtpTransceiverDirectionStopped;
    }

    return LKRTCRtpTransceiverDirectionInactive;
}

+ (LKRTCRtpEncodingParameters *)parseEncoding:(NSDictionary *)params {
    LKRTCRtpEncodingParameters *encoding = [LKRTCRtpEncodingParameters new];

    if (params[@"rid"] != nil) {
        [encoding setRid:params[@"rid"]];
    }
    if (params[@"active"] != nil) {
        [encoding setIsActive:((NSNumber *)params[@"active"]).boolValue];
    }
    if (params[@"maxBitrate"] != nil) {
        [encoding setMaxBitrateBps:(NSNumber *)params[@"maxBitrate"]];
    }
    if (params[@"minBitrate"] != nil) {
        [encoding setMinBitrateBps:(NSNumber *)params[@"minBitrate"]];
    }
    if (params[@"maxFramerate"] != nil) {
        [encoding setMaxFramerate:(NSNumber *)params[@"maxFramerate"]];
    }
    if (params[@"scaleResolutionDownBy"] != nil) {
        [encoding setScaleResolutionDownBy:(NSNumber *)params[@"scaleResolutionDownBy"]];
    }

    return encoding;
}

+ (LKRTCRtpTransceiverInit *)parseTransceiverOptions:(NSDictionary *)params {
    LKRTCRtpTransceiverInit *transceiverInit = [LKRTCRtpTransceiverInit new];

    NSString *direction = [params objectForKey:@"direction"];
    if (direction) {
        [transceiverInit setDirection:[LKRNSerializeUtils parseDirection:direction]];
    }

    NSArray *streamIds = [params objectForKey:@"streamIds"];
    if (streamIds) {
        [transceiverInit setStreamIds:streamIds];
    }

    NSArray *encodingsArray = [params objectForKey:@"sendEncodings"];
    if (encodingsArray) {
        NSMutableArray<LKRTCRtpEncodingParameters *> *sendEncodings = [NSMutableArray new];
        for (NSDictionary *encoding in encodingsArray) {
            [sendEncodings addObject:[self parseEncoding:encoding]];
        }
        [transceiverInit setSendEncodings:sendEncodings];
    }

    return transceiverInit;
}

+ (NSDictionary *)streamToJSONWithPeerConnectionId:(NSNumber *)id
                                            stream:(LKRTCMediaStream *)stream
                                    streamReactTag:(NSString *)streamReactTag {
    NSMutableDictionary *streamDictionary = [NSMutableDictionary new];

    streamDictionary[@"streamId"] = stream.streamId;
    streamDictionary[@"streamReactTag"] = streamReactTag;

    NSMutableArray *tracks = [NSMutableArray new];

    for (LKRTCAudioTrack *audioTrack in stream.audioTracks) {
        [tracks addObject:[LKRNSerializeUtils trackToJSONWithPeerConnectionId:id track:audioTrack]];
    }

    for (LKRTCVideoTrack *videoTrack in stream.videoTracks) {
        [tracks addObject:[LKRNSerializeUtils trackToJSONWithPeerConnectionId:id track:videoTrack]];
    }

    streamDictionary[@"tracks"] = tracks;

    return streamDictionary;
}
@end
