/// CDC's IIS web service (urn:cdc:iisb:2011): SOAP 1.2, document/literal,
/// two operations (third_party/cdc-iis-2011/cdc.wsdl):
/// - connectivityTest(echoBack) -> connectivityTestResponse(return)
/// - submitSingleMessage(username?, password?, facilityID?, hl7Message) ->
///   submitSingleMessageResponse(return)
/// Faults carry the WSDL's elements (fault, UnsupportedOperationFault,
/// SecurityFault, MessageTooLargeFault), each with Code, Reason and Detail, in
/// the SOAP 1.2 Fault's Detail.
///
/// This is the endpoint AIRA's connector calls (V2-PLAN.md). The operation is
/// the Body's first element, found by its local name, as AIRA's own server
/// does (smm-tester CDCWSDLServer.java looks for "connectivityTest" or
/// "submitSingleMessage" under any prefix).
///
/// username, password and facilityID are read and not checked: cicada has no
/// accounts, so SecurityFault is never sent.
library;

// XML text is joined with no space between pieces.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:xml/xml.dart';

/// The SOAP 1.2 envelope namespace.
const String soap12Namespace = 'http://www.w3.org/2003/05/soap-envelope';

/// The WSDL's target namespace.
const String cdcNamespace = 'urn:cdc:iisb:2011';

/// An HTTP reply.
class SoapReply {
  const new(this.status, this.body, this.contentType);

  final int status;
  final String body;
  final String contentType;
}

/// A fault in the WSDL's terms.
class _Fault {
  const new(
    this.element,
    this.code,
    this.reason,
    this.detail, {
    this.soapCode = 'env:Sender',
  });

  /// The WSDL element carried in the SOAP Detail.
  final String element;

  /// Its Code. The WSDL gives no values; these are the ones AIRA's own CDC
  /// WSDL server sends (smm-tester FaultDetail.java): UnknownFault 54353,
  /// UnsupportedOperation 8675309, MessageTooLarge 1313.
  final int code;
  final String reason;
  final String detail;

  /// The SOAP 1.2 fault code.
  final String soapCode;
}

/// Handles one SOAP request [body] with [service].
SoapReply handleSoap(String body, V2Service service) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(body);
  } on XmlException catch (e) {
    return _fault(
      _Fault('fault', 54353, 'UnknownFault', 'The request is not XML: $e'),
    );
  }
  final envelope = doc.rootElement;
  if (envelope.name.local != 'Envelope' ||
      envelope.namespaceUri != soap12Namespace) {
    // SOAP 1.2 Part 1, Table 4 (read 2026-12-27 at
    // www.w3.org/TR/soap12-part1/, verbatim): VersionMismatch is "The
    // faulting node found an invalid element information item instead of
    // the expected Envelope element information item. The namespace, local
    // name or both did not match". The WSDL binds SOAP 1.2 only.
    return _fault(
      const _Fault(
        'fault',
        54353,
        'UnknownFault',
        'Only SOAP 1.2 envelopes ($soap12Namespace) are served.',
        soapCode: 'env:VersionMismatch',
      ),
    );
  }
  // SOAP 1.2 Part 1, Table 2 (read 2026-12-27 at www.w3.org/TR/soap12-part1/,
  // verbatim): "Each SOAP intermediary and the ultimate SOAP receiver MUST
  // act in this role" (next), and "The ultimate receiver MUST act in this
  // role" (ultimateReceiver); a block with no role targets the ultimate
  // receiver. This service understands no header block, so any block
  // targeted at it with mustUnderstand true is answered env:MustUnderstand
  // (5.4.8), naming each in a NotUnderstood header block.
  final notUnderstood = [
    for (final block in _headerBlocks(envelope))
      if (_mustUnderstand(block) && _targetsUs(block)) block,
  ];
  if (notUnderstood.isNotEmpty) {
    return _fault(
      _Fault(
        'fault',
        54353,
        'UnknownFault',
        'Header blocks that must be understood are not: '
            '${notUnderstood.map(_qualified).join(', ')}.',
        soapCode: 'env:MustUnderstand',
      ),
      notUnderstood: notUnderstood,
    );
  }
  final operation = envelope.childElements
      .where((e) => e.name.local == 'Body')
      .firstOrNull
      ?.childElements
      .firstOrNull;
  String? child(String name) => operation?.childElements
      .where((e) => e.name.local == name)
      .firstOrNull
      ?.innerText;

  switch (operation?.name.local) {
    case 'connectivityTest':
      return _reply('connectivityTestResponse', child('echoBack') ?? '');
    case 'submitSingleMessage':
      final message = child('hl7Message');
      if (message == null || message.trim().isEmpty) {
        return _fault(
          const _Fault(
            'fault',
            54353,
            'UnknownFault',
            'submitSingleMessage has no hl7Message.',
          ),
        );
      }
      // One message per call: AIRA's server answers more than one with
      // MessageTooLargeFault ("More than one HL7 message was submitted").
      final msh = RegExp(r'(^|[\r\n])MSH\|').allMatches(message).length;
      if (msh > 1) {
        return _fault(
          _Fault(
            'MessageTooLargeFault',
            1313,
            'MessageTooLarge',
            'More than one HL7 message was submitted ($msh MSH segments); '
                'submit one message per call.',
          ),
        );
      }
      final String reply;
      try {
        reply = service.handle(message);
      } on FormatException catch (e) {
        return _fault(
          _Fault(
            'fault',
            54353,
            'UnknownFault',
            'hl7Message is not an HL7 message: ${e.message}',
          ),
        );
      } on Object catch (e) {
        // A failure of ours, not the sender's: env:Receiver, HTTP 500
        // (SOAP 1.2 Part 2, Table 20). The service keeps running.
        return _fault(
          _Fault(
            'fault',
            54353,
            'UnknownFault',
            'The message could not be processed: ${e.runtimeType}.',
            soapCode: 'env:Receiver',
          ),
        );
      }
      return _reply('submitSingleMessageResponse', reply);
    default:
      return _fault(
        _Fault(
          'UnsupportedOperationFault',
          8675309,
          'UnsupportedOperation',
          'Expected connectivityTest or submitSingleMessage; received '
              '"${operation?.name.local ?? 'nothing'}".',
        ),
      );
  }
}

Iterable<XmlElement> _headerBlocks(XmlElement envelope) =>
    envelope.childElements
        .where((e) => e.name.local == 'Header')
        .firstOrNull
        ?.childElements ??
    const [];

String? _envAttribute(XmlElement e, String name) => e.attributes
    .where(
      (a) => a.name.local == name && a.name.namespaceUri == soap12Namespace,
    )
    .firstOrNull
    ?.value
    .trim();

bool _mustUnderstand(XmlElement block) =>
    const {'true', '1'}.contains(_envAttribute(block, 'mustUnderstand'));

bool _targetsUs(XmlElement block) => const {
  null,
  '$soap12Namespace/role/next',
  '$soap12Namespace/role/ultimateReceiver',
}.contains(_envAttribute(block, 'role'));

String _qualified(XmlElement b) => '{${b.namespaceUri ?? ''}}${b.name.local}';

String _notUnderstood((int, XmlElement) entry) {
  final (i, b) = entry;
  final ns = b.namespaceUri ?? '';
  // A block in no namespace gets an unprefixed name. Namespaces in XML 1.0,
  // "No Prefix Undeclaring" (read 2026-12-27 at www.w3.org/TR/xml-names/,
  // verbatim): "In a namespace declaration for a prefix (i.e., where the
  // NSAttName is a PrefixedAttName), the attribute value MUST NOT be empty."
  // The reply declares no default namespace, so the bare name is in none.
  if (ns.isEmpty) {
    return '<env:NotUnderstood qname="${b.name.local}"/>';
  }
  return '<env:NotUnderstood qname="nu$i:${b.name.local}" '
      'xmlns:nu$i="${_xmlText(ns).replaceAll('"', '&quot;')}"/>';
}

/// Text for an XML element. A carriage return, which ends each HL7 segment,
/// is written as a character reference: XML 1.0 section 2.11 (read 2026-12-27
/// at www.w3.org/TR/xml/, verbatim): "all #xD characters literally present in
/// an XML document are either removed or replaced by #xA characters before
/// any other processing is done".
String _xmlText(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('\r', '&#13;');

const _head = '<?xml version="1.0" encoding="UTF-8"?>';

/// The reply's text in a CDATA section, carriage returns kept as they are.
///
/// AIRA's reference CDC server (immregistries/smm-tester, `cdc/Processor.java`
/// at f48e5ae6, read 2026-12-28, verbatim:
/// `out.print("        <return><![CDATA[");`)
/// writes the HL7 reply this way, and its own description says it "responds
/// exactly as expected by NIST test cases". AIRA's forecast reader
/// (VaccineForecastConnector `IISConnector.sendRequest`, ff8008ba) is no XML
/// parser: it takes the text from "MSH|" to the next "</", strips "]]>", undoes
/// only "&amp;", and splits segments at line ends, so a carriage return written
/// as "&#13;" left the whole reply one segment and nothing in it was read
/// (measured 2026-12-28, tool/run_aira_proof.sh). The cost, by XML 1.0 section
/// 2.11: an XML parser hands its caller a line feed for each carriage return.
/// A "]]>" in the text is split across two sections. The connectivityTest
/// echo goes the same way (smm-tester writes that one as plain text).
String _cdata(String s) =>
    '<![CDATA[${s.replaceAll(']]>', ']]]]><![CDATA[>')}]]>';

SoapReply _reply(String element, String value) => SoapReply(
  200,
  '$_head<env:Envelope xmlns:env="$soap12Namespace"><env:Body>'
      '<$element xmlns="$cdcNamespace"><return>${_cdata(value)}</return>'
      '</$element></env:Body></env:Envelope>',
  // The WSDL's wsaw:Action for each output.
  'application/soap+xml; charset=UTF-8; action="$cdcNamespace:$element"',
);

/// A SOAP 1.2 fault. The HTTP status follows SOAP 1.2 Part 2, Table 20
/// ("SOAP Fault to HTTP Status Mapping", read 2026-12-27 at
/// www.w3.org/TR/soap12-part2/, verbatim): env:Sender 400,
/// env:VersionMismatch and env:Receiver 500.
SoapReply _fault(_Fault f, {List<XmlElement> notUnderstood = const []}) {
  // SOAP 1.2 Part 1, 5.4.7 (verbatim): with env:VersionMismatch "it SHOULD
  // provide an Upgrade SOAP header block".
  final upgrade = f.soapCode == 'env:VersionMismatch'
      ? '<env:Header><env:Upgrade><env:SupportedEnvelope qname="ns1:Envelope" '
            'xmlns:ns1="$soap12Namespace"/></env:Upgrade></env:Header>'
      : notUnderstood.isEmpty
      ? ''
      : '<env:Header>${notUnderstood.indexed.map(_notUnderstood).join()}'
            '</env:Header>';
  return SoapReply(
    f.soapCode == 'env:Sender' ? 400 : 500,
    '$_head<env:Envelope xmlns:env="$soap12Namespace">$upgrade<env:Body>'
        '<env:Fault><env:Code><env:Value>${f.soapCode}</env:Value></env:Code>'
        '<env:Reason><env:Text xml:lang="en">${_xmlText(f.detail)}</env:Text>'
        '</env:Reason><env:Detail><${f.element} xmlns="$cdcNamespace">'
        '<Code>${f.code}</Code><Reason>${f.reason}</Reason>'
        '<Detail>${_xmlText(f.detail)}</Detail></${f.element}></env:Detail>'
        '</env:Fault></env:Body></env:Envelope>',
    'application/soap+xml; charset=UTF-8',
  );
}
