// Legal texts of Brovial GmbH (Impressum, Datenschutzerklärung, Terms and
// Conditions), taken from the PDFs Brovial supplied. Kept word for word;
// only line breaks from the PDF export were repaired. The generator's
// internal notes and the footer draft at the end of the privacy PDF are not
// part of the published text.

/// What a block is drawn as.
enum LegalBlockKind { title, heading, subheading, paragraph, lines, bullets, link }

/// One piece of a legal text: a heading, a paragraph, address lines, a
/// bullet list or a link on its own line.
class LegalBlock {
  const LegalBlock.title(this.text) : kind = LegalBlockKind.title, items = const [];
  const LegalBlock.heading(this.text) : kind = LegalBlockKind.heading, items = const [];
  const LegalBlock.subheading(this.text) : kind = LegalBlockKind.subheading, items = const [];
  const LegalBlock.paragraph(this.text) : kind = LegalBlockKind.paragraph, items = const [];
  const LegalBlock.lines(this.items) : kind = LegalBlockKind.lines, text = '';
  const LegalBlock.bullets(this.items) : kind = LegalBlockKind.bullets, text = '';
  const LegalBlock.link(this.text) : kind = LegalBlockKind.link, items = const [];

  final LegalBlockKind kind;

  /// Heading, paragraph or URL text.
  final String text;

  /// Address lines or bullet items.
  final List<String> items;
}

/// A legal text in one language ('de' or 'en').
class LegalDocument {
  const LegalDocument({required this.language, required this.blocks});

  final String language;
  final List<LegalBlock> blocks;
}

// Short local names keep the texts below readable.
typedef _B = LegalBlock;

const imprintDe = LegalDocument(language: 'de', blocks: [
  _B.title('Impressum'),
  _B.heading('Angaben gemäß § 5 DDG'),
  _B.lines(['Brovial GmbH', 'Westbahnhof 5', '38118 Braunschweig', 'Deutschland']),
  _B.paragraph('Vertreten durch den Geschäftsführer: Omar Taradeh'),
  _B.heading('Kontakt'),
  _B.lines(['Telefon: +49 1520 8276840', 'E-Mail: info@brovial.de', 'Website: https://www.brovial.de/']),
  _B.heading('Handelsregister'),
  _B.lines(['Registergericht: Amtsgericht Braunschweig', 'Registernummer: HRB 212273']),
  _B.heading('Umsatzsteuer-Identifikationsnummer'),
  _B.paragraph('Umsatzsteuer-Identifikationsnummer gemäß § 27a Umsatzsteuergesetz: DE454868990'),
  _B.heading('Redaktionell verantwortlich'),
  _B.lines(['Omar Taradeh', 'Westbahnhof 5', '38118 Braunschweig']),
  _B.heading('Verbraucherstreitbeilegung gemäß § 36 VSBG'),
  _B.paragraph(
    'Wir sind weder bereit noch verpflichtet, an Streitbeilegungsverfahren vor einer '
    'Verbraucherschlichtungsstelle teilzunehmen.',
  ),
]);

const privacyDe = LegalDocument(language: 'de', blocks: [
  _B.title('Datenschutzerklärung'),
  _B.heading('1. Datenschutz auf einen Blick'),
  _B.subheading('Allgemeine Hinweise'),
  _B.paragraph(
    'Die folgenden Hinweise geben einen einfachen Überblick darüber, was mit Ihren personenbezogenen '
    'Daten passiert, wenn Sie diese Website besuchen. Personenbezogene Daten sind alle Daten, mit denen '
    'Sie persönlich identifiziert werden können. Ausführliche Informationen zum Thema Datenschutz '
    'entnehmen Sie unserer unter diesem Text aufgeführten Datenschutzerklärung.',
  ),
  _B.subheading('Datenerfassung auf dieser Website'),
  _B.subheading('Wer ist verantwortlich für die Datenerfassung auf dieser Website?'),
  _B.paragraph(
    'Die Datenverarbeitung auf dieser Website erfolgt durch den Websitebetreiber. Dessen Kontaktdaten '
    'können Sie dem Abschnitt „Hinweis zur Verantwortlichen Stelle“ in dieser Datenschutzerklärung '
    'entnehmen.',
  ),
  _B.subheading('Wie erfassen wir Ihre Daten?'),
  _B.paragraph(
    'Ihre Daten werden zum einen dadurch erhoben, dass Sie uns diese mitteilen. Hierbei kann es sich z. B. '
    'um Daten handeln, die Sie in ein Kontaktformular eingeben.',
  ),
  _B.paragraph(
    'Andere Daten werden automatisch oder nach Ihrer Einwilligung beim Besuch der Website durch unsere '
    'IT-Systeme erfasst. Das sind vor allem technische Daten (z. B. Internetbrowser, Betriebssystem oder '
    'Uhrzeit des Seitenaufrufs). Die Erfassung dieser Daten erfolgt automatisch, sobald Sie diese Website '
    'betreten.',
  ),
  _B.subheading('Wofür nutzen wir Ihre Daten?'),
  _B.paragraph(
    'Ein Teil der Daten wird erhoben, um eine fehlerfreie Bereitstellung der Website zu gewährleisten. '
    'Andere Daten können zur Analyse Ihres Nutzerverhaltens verwendet werden. Sofern über die Website '
    'Verträge geschlossen oder angebahnt werden können, werden die übermittelten Daten auch für '
    'Vertragsangebote, Bestellungen oder sonstige Auftragsanfragen verarbeitet.',
  ),
  _B.subheading('Welche Rechte haben Sie bezüglich Ihrer Daten?'),
  _B.paragraph(
    'Sie haben jederzeit das Recht, unentgeltlich Auskunft über Herkunft, Empfänger und Zweck Ihrer '
    'gespeicherten personenbezogenen Daten zu erhalten. Sie haben außerdem ein Recht, die Berichtigung '
    'oder Löschung dieser Daten zu verlangen. Wenn Sie eine Einwilligung zur Datenverarbeitung erteilt '
    'haben, können Sie diese Einwilligung jederzeit für die Zukunft widerrufen. Außerdem haben Sie das '
    'Recht, unter bestimmten Umständen die Einschränkung der Verarbeitung Ihrer personenbezogenen '
    'Daten zu verlangen.',
  ),
  _B.paragraph('Des Weiteren steht Ihnen ein Beschwerderecht bei der zuständigen Aufsichtsbehörde zu.'),
  _B.paragraph('Hierzu sowie zu weiteren Fragen zum Thema Datenschutz können Sie sich jederzeit an uns wenden.'),

  _B.heading('2. Hosting'),
  _B.paragraph('Wir hosten die Inhalte unserer Website bei folgendem Anbieter:'),
  _B.subheading('Externes Hosting'),
  _B.paragraph(
    'Diese Website wird extern gehostet. Die personenbezogenen Daten, die auf dieser Website erfasst '
    'werden, werden auf den Servern des Hosters / der Hoster gespeichert. Hierbei kann es sich v. a. um IP-'
    'Adressen, Kontaktanfragen, Meta- und Kommunikationsdaten, Vertragsdaten, Kontaktdaten, Namen, '
    'Websitezugriffe und sonstige Daten, die über eine Website generiert werden, handeln.',
  ),
  _B.paragraph(
    'Das externe Hosting erfolgt zum Zwecke der Vertragserfüllung gegenüber unseren potenziellen und '
    'bestehenden Kunden (Art. 6 Abs. 1 lit. b DSGVO) und im Interesse einer sicheren, schnellen und '
    'effizienten Bereitstellung unseres Online-Angebots durch einen professionellen Anbieter (Art. 6 Abs. 1 '
    'lit. f DSGVO).',
  ),
  _B.paragraph(
    'Sofern eine entsprechende Einwilligung abgefragt wurde, erfolgt die Verarbeitung ausschließlich auf '
    'Grundlage von Art. 6 Abs. 1 lit. a DSGVO und § 25 Abs. 1 TDDDG, soweit die Einwilligung die '
    'Speicherung von Cookies oder den Zugriff auf Informationen im Endgerät des Nutzers (z. B. Device-'
    'Fingerprinting) im Sinne des TDDDG umfasst. Die Einwilligung ist jederzeit widerrufbar.',
  ),
  _B.paragraph(
    'Unser(e) Hoster wird bzw. werden Ihre Daten nur insoweit verarbeiten, wie dies zur Erfüllung seiner '
    'Leistungspflichten erforderlich ist und unsere Weisungen in Bezug auf diese Daten befolgen.',
  ),
  _B.paragraph('Wir setzen folgende(n) Hoster ein:'),
  _B.lines(['Hostinger']),

  _B.heading('3. Allgemeine Hinweise und Pflichtinformationen'),
  _B.subheading('Datenschutz'),
  _B.paragraph(
    'Die Betreiber dieser Seiten nehmen den Schutz Ihrer persönlichen Daten sehr ernst. Wir behandeln Ihre '
    'personenbezogenen Daten vertraulich und entsprechend den gesetzlichen Datenschutzvorschriften '
    'sowie dieser Datenschutzerklärung.',
  ),
  _B.paragraph('Wenn Sie diese Website benutzen, werden verschiedene personenbezogene Daten erhoben.'),
  _B.paragraph(
    'Personenbezogene Daten sind Daten, mit denen Sie persönlich identifiziert werden können. Die '
    'vorliegende Datenschutzerklärung erläutert, welche Daten wir erheben und wofür wir sie nutzen. Sie '
    'erläutert auch, wie und zu welchem Zweck das geschieht.',
  ),
  _B.paragraph(
    'Wir weisen darauf hin, dass die Datenübertragung im Internet (z. B. bei der Kommunikation per E-Mail) '
    'Sicherheitslücken aufweisen kann. Ein lückenloser Schutz der Daten vor dem Zugriff durch Dritte ist '
    'nicht möglich.',
  ),
  _B.subheading('Hinweis zur verantwortlichen Stelle'),
  _B.paragraph('Die verantwortliche Stelle für die Datenverarbeitung auf dieser Website ist:'),
  _B.lines([
    'Omar Taradeh',
    'Westbahnhof 5, 38118 Braunschweig',
    'Telefon: 0177 7775924',
    'E-Mail: info@brovial.de',
  ]),
  _B.paragraph(
    'Verantwortliche Stelle ist die natürliche oder juristische Person, die allein oder gemeinsam mit anderen '
    'über die Zwecke und Mittel der Verarbeitung von personenbezogenen Daten (z. B. Namen, E-Mail-'
    'Adressen o. Ä.) entscheidet.',
  ),
  _B.subheading('Speicherdauer'),
  _B.paragraph(
    'Soweit innerhalb dieser Datenschutzerklärung keine speziellere Speicherdauer genannt wurde, '
    'verbleiben Ihre personenbezogenen Daten bei uns, bis der Zweck für die Datenverarbeitung entfällt. '
    'Wenn Sie ein berechtigtes Löschersuchen geltend machen oder eine Einwilligung zur '
    'Datenverarbeitung widerrufen, werden Ihre Daten gelöscht, sofern wir keine anderen rechtlich '
    'zulässigen Gründe für die Speicherung Ihrer personenbezogenen Daten haben (z. B. steuer- oder '
    'handelsrechtliche Aufbewahrungsfristen); im letztgenannten Fall erfolgt die Löschung nach Fortfall '
    'dieser Gründe.',
  ),
  _B.subheading('Allgemeine Hinweise zu den Rechtsgrundlagen der Datenverarbeitung auf dieser Website'),
  _B.paragraph(
    'Sofern Sie in die Datenverarbeitung eingewilligt haben, verarbeiten wir Ihre '
    'personenbezogenen Daten auf Grundlage von Art. 6 Abs. 1 lit. a DSGVO bzw. Art. 9 Abs. 2 lit. a DSGVO, '
    'sofern besondere Datenkategorien nach Art. 9 Abs. 1 DSGVO verarbeitet werden. Im Falle einer '
    'ausdrücklichen Einwilligung in die Übertragung personenbezogener Daten in Drittstaaten erfolgt die '
    'Datenverarbeitung außerdem auf Grundlage von Art. 49 Abs. 1 lit. a DSGVO. Sofern Sie in die '
    'Speicherung von Cookies oder in den Zugriff auf Informationen in Ihr Endgerät (z. B. via Device-'
    'Fingerprinting) eingewilligt haben, erfolgt die Datenverarbeitung zusätzlich auf Grundlage von § 25 Abs. '
    '1 TDDDG. Die Einwilligung ist jederzeit widerrufbar. Sind Ihre Daten zur Vertragserfüllung oder zur '
    'Durchführung vorvertraglicher Maßnahmen erforderlich, verarbeiten wir Ihre Daten auf Grundlage des '
    'Art. 6 Abs. 1 lit. b DSGVO. Des Weiteren verarbeiten wir Ihre Daten, sofern diese zur Erfüllung einer '
    'rechtlichen Verpflichtung erforderlich sind auf Grundlage von Art. 6 Abs. 1 lit. c DSGVO.',
  ),
  _B.paragraph(
    'Die Datenverarbeitung kann ferner auf Grundlage unseres berechtigten Interesses nach Art. 6 Abs. 1 lit. '
    'f DSGVO erfolgen. Über die jeweils im Einzelfall einschlägigen Rechtsgrundlagen wird in den folgenden '
    'Absätzen dieser Datenschutzerklärung informiert.',
  ),
  _B.subheading(
    'Hinweis zur Datenweitergabe in datenschutzrechtlich nicht sichere Drittstaaten sowie '
    'die Weitergabe an US-Unternehmen, die nicht DPF-zertifiziert sind',
  ),
  _B.paragraph(
    'Wir verwenden unter anderem Tools '
    'von Unternehmen mit Sitz in datenschutzrechtlich nicht sicheren Drittstaaten sowie US-Tools, deren '
    'Anbieter nicht nach dem EU-US-Data Privacy Framework (DPF) zertifiziert sind. Wenn diese Tools aktiv '
    'sind, können Ihre personenbezogenen Daten in diese Staaten übertragen und dort verarbeitet werden. '
    'Wir weisen darauf hin, dass in datenschutzrechtlich unsicheren Drittstaaten kein mit der EU '
    'vergleichbares Datenschutzniveau garantiert werden kann.',
  ),
  _B.paragraph(
    'Wir weisen darauf hin, dass die USA als sicherer Drittstaat grundsätzlich ein mit der EU vergleichbares '
    'Datenschutzniveau aufweisen. Eine Datenübertragung in die USA ist danach zulässig, wenn der '
    'Empfänger eine Zertifizierung unter dem „EU-US Data Privacy Framework“ (DPF) besitzt oder über '
    'geeignete zusätzliche Garantien verfügt. Informationen zu Übermittlungen an Drittstaaten '
    'einschließlich der Datenempfänger finden Sie in dieser Datenschutzerklärung.',
  ),
  _B.subheading('Empfänger von personenbezogenen Daten'),
  _B.paragraph(
    'Im Rahmen unserer Geschäftstätigkeit arbeiten wir mit verschiedenen externen Stellen zusammen. '
    'Dabei ist teilweise auch eine Übermittlung von personenbezogenen Daten an diese externen Stellen '
    'erforderlich.',
  ),
  _B.paragraph(
    'Wir geben personenbezogene Daten nur dann an externe Stellen weiter, wenn dies im Rahmen einer '
    'Vertragserfüllung erforderlich ist, wenn wir gesetzlich hierzu verpflichtet sind (z. B. Weitergabe von '
    'Daten an Steuerbehörden), wenn wir ein berechtigtes Interesse nach Art. 6 Abs. 1 lit. f DSGVO an der '
    'Weitergabe haben oder wenn eine sonstige Rechtsgrundlage die Datenweitergabe erlaubt. Beim '
    'Einsatz von Auftragsverarbeitern geben wir personenbezogene Daten unserer Kunden nur auf '
    'Grundlage eines gültigen Vertrags über Auftragsverarbeitung weiter. Im Falle einer gemeinsamen '
    'Verarbeitung wird ein Vertrag über gemeinsame Verarbeitung geschlossen.',
  ),
  _B.subheading('Widerruf Ihrer Einwilligung zur Datenverarbeitung'),
  _B.paragraph(
    'Viele Datenverarbeitungsvorgänge sind nur mit Ihrer ausdrücklichen Einwilligung möglich. Sie können '
    'eine bereits erteilte Einwilligung jederzeit widerrufen. Die Rechtmäßigkeit der bis zum Widerruf '
    'erfolgten Datenverarbeitung bleibt vom Widerruf unberührt.',
  ),
  _B.subheading(
    'Widerspruchsrecht gegen die Datenerhebung in besonderen Fällen sowie gegen '
    'Direktwerbung (Art. 21 DSGVO)',
  ),
  _B.paragraph(
    'WENN DIE DATENVERARBEITUNG AUF GRUNDLAGE VON ART. 6 ABS. 1 '
    'LIT. E ODER F DSGVO ERFOLGT, HABEN SIE JEDERZEIT DAS RECHT, AUS GRÜNDEN, DIE SICH AUS IHRER '
    'BESONDEREN SITUATION ERGEBEN, GEGEN DIE VERARBEITUNG IHRER PERSONENBEZOGENEN DATEN '
    'WIDERSPRUCH EINZULEGEN; DIES GILT AUCH FÜR EIN AUF DIESE BESTIMMUNGEN GESTÜTZTES '
    'PROFILING. DIE JEWEILIGE RECHTSGRUNDLAGE, AUF DENEN EINE VERARBEITUNG BERUHT, '
    'ENTNEHMEN SIE DIESER DATENSCHUTZERKLÄRUNG. WENN SIE WIDERSPRUCH EINLEGEN, WERDEN '
    'WIR IHRE BETROFFENEN PERSONENBEZOGENEN DATEN NICHT MEHR VERARBEITEN, ES SEI DENN, WIR '
    'KÖNNEN ZWINGENDE SCHUTZWÜRDIGE GRÜNDE FÜR DIE VERARBEITUNG NACHWEISEN, DIE IHRE '
    'INTERESSEN, RECHTE UND FREIHEITEN ÜBERWIEGEN ODER DIE VERARBEITUNG DIENT DER '
    'GELTENDMACHUNG, AUSÜBUNG ODER VERTEIDIGUNG VON RECHTSANSPRÜCHEN (WIDERSPRUCH '
    'NACH ART. 21 ABS. 1 DSGVO).',
  ),
  _B.paragraph(
    'WERDEN IHRE PERSONENBEZOGENEN DATEN VERARBEITET, UM DIREKTWERBUNG ZU BETREIBEN, SO '
    'HABEN SIE DAS RECHT, JEDERZEIT WIDERSPRUCH GEGEN DIE VERARBEITUNG SIE BETREFFENDER '
    'PERSONENBEZOGENER DATEN ZUM ZWECKE DERARTIGER WERBUNG EINZULEGEN; DIES GILT AUCH '
    'FÜR DAS PROFILING, SOWEIT ES MIT SOLCHER DIREKTWERBUNG IN VERBINDUNG STEHT. WENN SIE '
    'WIDERSPRECHEN, WERDEN IHRE PERSONENBEZOGENEN DATEN ANSCHLIESSEND NICHT MEHR ZUM '
    'ZWECKE DER DIREKTWERBUNG VERWENDET (WIDERSPRUCH NACH ART. 21 ABS. 2 DSGVO).',
  ),
  _B.subheading('Beschwerderecht bei der zuständigen Aufsichtsbehörde'),
  _B.paragraph(
    'Im Falle von Verstößen gegen die DSGVO steht den Betroffenen ein Beschwerderecht bei einer '
    'Aufsichtsbehörde, insbesondere in dem Mitgliedstaat ihres gewöhnlichen Aufenthalts, ihres '
    'Arbeitsplatzes oder des Orts des mutmaßlichen Verstoßes zu. Das Beschwerderecht besteht '
    'unbeschadet anderweitiger verwaltungsrechtlicher oder gerichtlicher Rechtsbehelfe.',
  ),
  _B.subheading('Recht auf Datenübertragbarkeit'),
  _B.paragraph(
    'Sie haben das Recht, Daten, die wir auf Grundlage Ihrer Einwilligung oder in Erfüllung eines Vertrags '
    'automatisiert verarbeiten, an sich oder an einen Dritten in einem gängigen, maschinenlesbaren Format '
    'aushändigen zu lassen. Sofern Sie die direkte Übertragung der Daten an einen anderen '
    'Verantwortlichen verlangen, erfolgt dies nur, soweit es technisch machbar ist.',
  ),
  _B.subheading('Auskunft, Berichtigung und Löschung'),
  _B.paragraph(
    'Sie haben im Rahmen der geltenden gesetzlichen Bestimmungen jederzeit das Recht auf unentgeltliche '
    'Auskunft über Ihre gespeicherten personenbezogenen Daten, deren Herkunft und Empfänger und den '
    'Zweck der Datenverarbeitung und ggf. ein Recht auf Berichtigung oder Löschung dieser Daten. Hierzu '
    'sowie zu weiteren Fragen zum Thema personenbezogene Daten können Sie sich jederzeit an uns '
    'wenden.',
  ),
  _B.subheading('Recht auf Einschränkung der Verarbeitung'),
  _B.paragraph(
    'Sie haben das Recht, die Einschränkung der Verarbeitung Ihrer personenbezogenen Daten zu verlangen. '
    'Hierzu können Sie sich jederzeit an uns wenden. Das Recht auf Einschränkung der Verarbeitung besteht '
    'in folgenden Fällen:',
  ),
  _B.bullets([
    'Wenn Sie die Richtigkeit Ihrer bei uns gespeicherten personenbezogenen Daten '
        'bestreiten, benötigen wir in der Regel Zeit, um dies zu überprüfen. Für die Dauer der Prüfung haben Sie '
        'das Recht, die Einschränkung der Verarbeitung Ihrer personenbezogenen Daten zu verlangen.',
    'Wenn die Verarbeitung Ihrer personenbezogenen Daten unrechtmäßig geschah/geschieht, können Sie '
        'statt der Löschung die Einschränkung der Datenverarbeitung verlangen.',
    'Wenn wir Ihre personenbezogenen Daten nicht mehr benötigen, Sie sie jedoch zur Ausübung, '
        'Verteidigung oder Geltendmachung von Rechtsansprüchen benötigen, haben Sie das Recht, statt der '
        'Löschung die Einschränkung der Verarbeitung Ihrer personenbezogenen Daten zu verlangen.',
    'Wenn Sie einen Widerspruch nach Art. 21 Abs. 1 DSGVO eingelegt haben, muss eine Abwägung '
        'zwischen Ihren und unseren Interessen vorgenommen werden. Solange noch nicht feststeht, wessen '
        'Interessen überwiegen, haben Sie das Recht, die Einschränkung der Verarbeitung Ihrer '
        'personenbezogenen Daten zu verlangen.',
  ]),
  _B.paragraph(
    'Wenn Sie die Verarbeitung Ihrer personenbezogenen Daten eingeschränkt haben, dürfen diese Daten – '
    'von ihrer Speicherung abgesehen – nur mit Ihrer Einwilligung oder zur Geltendmachung, Ausübung '
    'oder Verteidigung von Rechtsansprüchen oder zum Schutz der Rechte einer anderen natürlichen oder '
    'juristischen Person oder aus Gründen eines wichtigen öffentlichen Interesses der Europäischen Union '
    'oder eines Mitgliedstaats verarbeitet werden.',
  ),

  _B.heading('4. Datenerfassung auf dieser Website'),
  _B.subheading('Cookies'),
  _B.paragraph(
    'Unsere Internetseiten verwenden so genannte „Cookies“. Cookies sind kleine Datenpakete und richten '
    'auf Ihrem Endgerät keinen Schaden an. Sie werden entweder vorübergehend für die Dauer einer '
    'Sitzung (Session-Cookies) oder dauerhaft (permanente Cookies) auf Ihrem Endgerät gespeichert. '
    'Session-Cookies werden nach Ende Ihres Besuchs automatisch gelöscht. Permanente Cookies bleiben '
    'auf Ihrem Endgerät gespeichert, bis Sie diese selbst löschen oder eine automatische Löschung durch '
    'Ihren Webbrowser erfolgt.',
  ),
  _B.paragraph(
    'Cookies können von uns (First-Party-Cookies) oder von Drittunternehmen stammen (sog. Third-Party-'
    'Cookies). Third-Party-Cookies ermöglichen die Einbindung bestimmter Dienstleistungen von '
    'Drittunternehmen innerhalb von Webseiten (z. B. Cookies zur Abwicklung von '
    'Zahlungsdienstleistungen).',
  ),
  _B.paragraph(
    'Cookies haben verschiedene Funktionen. Zahlreiche Cookies sind technisch notwendig, da bestimmte '
    'Webseitenfunktionen ohne diese nicht funktionieren würden (z. B. die Warenkorbfunktion oder die '
    'Anzeige von Videos). Andere Cookies können zur Auswertung des Nutzerverhaltens oder zu '
    'Werbezwecken verwendet werden.',
  ),
  _B.paragraph(
    'Cookies, die zur Durchführung des elektronischen Kommunikationsvorgangs, zur Bereitstellung '
    'bestimmter, von Ihnen erwünschter Funktionen (z. B. für die Warenkorbfunktion) oder zur Optimierung '
    'der Website (z. B. Cookies zur Messung des Webpublikums) erforderlich sind (notwendige Cookies), '
    'werden auf Grundlage von Art. 6 Abs. 1 lit. f DSGVO gespeichert, sofern keine andere Rechtsgrundlage '
    'angegeben wird.',
  ),
  _B.paragraph(
    'Der Websitebetreiber hat ein berechtigtes Interesse an der Speicherung von notwendigen Cookies zur '
    'technisch fehlerfreien und optimierten Bereitstellung seiner Dienste. Sofern eine Einwilligung zur '
    'Speicherung von Cookies und vergleichbaren Wiedererkennungstechnologien abgefragt wurde, erfolgt '
    'die Verarbeitung ausschließlich auf Grundlage dieser Einwilligung (Art. 6 Abs. 1 lit. a DSGVO und § 25 '
    'Abs. 1 TDDDG); die Einwilligung ist jederzeit widerrufbar.',
  ),
  _B.paragraph(
    'Sie können Ihren Browser so einstellen, dass Sie über das Setzen von Cookies informiert werden und '
    'Cookies nur im Einzelfall erlauben, die Annahme von Cookies für bestimmte Fälle oder generell '
    'ausschließen sowie das automatische Löschen der Cookies beim Schließen des Browsers aktivieren. Bei '
    'der Deaktivierung von Cookies kann die Funktionalität dieser Website eingeschränkt sein.',
  ),
  _B.paragraph(
    'Welche Cookies und Dienste auf dieser Website eingesetzt werden, können Sie dieser '
    'Datenschutzerklärung entnehmen.',
  ),
  _B.subheading('Server-Log-Dateien'),
  _B.paragraph(
    'Der Provider der Seiten erhebt und speichert automatisch Informationen in so genannten Server-Log-'
    'Dateien, die Ihr Browser automatisch an uns übermittelt. Dies sind:',
  ),
  _B.bullets([
    'Browsertyp und Browserversion',
    'verwendetes Betriebssystem',
    'Referrer URL',
    'Hostname des zugreifenden Rechners',
    'Uhrzeit der Serveranfrage',
    'IP-Adresse',
  ]),
  _B.paragraph('Eine Zusammenführung dieser Daten mit anderen Datenquellen wird nicht vorgenommen.'),
  _B.paragraph(
    'Die Erfassung dieser Daten erfolgt auf Grundlage von Art. 6 Abs. 1 lit. f DSGVO. Der Websitebetreiber '
    'hat ein berechtigtes Interesse an der technisch fehlerfreien Darstellung und der Optimierung seiner '
    'Website – hierzu müssen die Server-Log-Files erfasst werden.',
  ),
  _B.subheading('Kontaktformular'),
  _B.paragraph(
    'Wenn Sie uns per Kontaktformular Anfragen zukommen lassen, werden Ihre Angaben aus dem '
    'Anfrageformular inklusive der von Ihnen dort angegebenen Kontaktdaten zwecks Bearbeitung der '
    'Anfrage und für den Fall von Anschlussfragen bei uns gespeichert. Diese Daten geben wir nicht ohne '
    'Ihre Einwilligung weiter.',
  ),
  _B.paragraph(
    'Die Verarbeitung dieser Daten erfolgt auf Grundlage von Art. 6 Abs. 1 lit. b DSGVO, sofern Ihre Anfrage '
    'mit der Erfüllung eines Vertrags zusammenhängt oder zur Durchführung vorvertraglicher Maßnahmen '
    'erforderlich ist. In allen übrigen Fällen beruht die Verarbeitung auf unserem berechtigten Interesse an '
    'der effektiven Bearbeitung der an uns gerichteten Anfragen (Art. 6 Abs. 1 lit. f DSGVO) oder auf Ihrer '
    'Einwilligung (Art. 6 Abs. 1 lit. a DSGVO) sofern diese abgefragt wurde; die Einwilligung ist jederzeit '
    'widerrufbar.',
  ),
  _B.paragraph(
    'Die von Ihnen im Kontaktformular eingegebenen Daten verbleiben bei uns, bis Sie uns zur Löschung '
    'auffordern, Ihre Einwilligung zur Speicherung widerrufen oder der Zweck für die Datenspeicherung '
    'entfällt (z. B. nach abgeschlossener Bearbeitung Ihrer Anfrage). Zwingende gesetzliche Bestimmungen – '
    'insbesondere Aufbewahrungsfristen – bleiben unberührt.',
  ),

  _B.heading('5. Soziale Medien'),
  _B.subheading('Facebook'),
  _B.paragraph(
    'Auf dieser Website sind Elemente des sozialen Netzwerks Facebook integriert. Anbieter dieses Dienstes '
    'ist die Meta Platforms Ireland Limited, Merrion Road, Dublin 4, D04 X2K5, Irland. Die erfassten Daten '
    'werden nach Aussage von Facebook jedoch auch in die USA und in andere Drittländer übertragen.',
  ),
  _B.paragraph('Eine Übersicht über die Facebook Social-Media-Elemente finden Sie hier:'),
  _B.link('https://developers.facebook.com/docs/plugins/?locale=de_DE'),
  _B.paragraph(
    'Wenn das Social-Media-Element aktiv ist, wird eine direkte Verbindung zwischen Ihrem Endgerät und '
    'dem Facebook-Server hergestellt. Facebook erhält dadurch die Information, dass Sie mit Ihrer IP-'
    'Adresse diese Website besucht haben. Wenn Sie den Facebook „Like-Button“ anklicken, während Sie in '
    'Ihrem Facebook-Account eingeloggt sind, können Sie die Inhalte dieser Website auf Ihrem Facebook-'
    'Profil verlinken.',
  ),
  _B.paragraph(
    'Dadurch kann Facebook den Besuch dieser Website Ihrem Benutzerkonto zuordnen. Wir weisen darauf '
    'hin, dass wir als Anbieter der Seiten keine Kenntnis vom Inhalt der übermittelten Daten sowie deren '
    'Nutzung durch Facebook erhalten. Weitere Informationen hierzu finden Sie in der '
    'Datenschutzerklärung von Facebook unter:',
  ),
  _B.link('https://de-de.facebook.com/privacy/explanation'),
  _B.paragraph(
    'Die Nutzung dieses Dienstes erfolgt auf Grundlage Ihrer Einwilligung nach Art. 6 Abs. 1 lit. a DSGVO und '
    '§ 25 Abs. 1 TDDDG. Die Einwilligung ist jederzeit widerrufbar.',
  ),
  _B.paragraph(
    'Soweit mit Hilfe des hier beschriebenen Tools personenbezogene Daten auf unserer Website erfasst '
    'und an Facebook weitergeleitet werden, sind wir und die Meta Platforms Ireland Limited, 4 Grand Canal '
    'Square, Grand Canal Harbour, Dublin 2, Irland gemeinsam für diese Datenverarbeitung verantwortlich '
    '(Art. 26 DSGVO). Die gemeinsame Verantwortlichkeit beschränkt sich dabei ausschließlich auf die '
    'Erfassung der Daten und deren Weitergabe an Facebook. Die nach der Weiterleitung erfolgende '
    'Verarbeitung durch Facebook ist nicht Teil der gemeinsamen Verantwortung. Die uns gemeinsam '
    'obliegenden Verpflichtungen wurden in einer Vereinbarung über gemeinsame Verarbeitung '
    'festgehalten. Den Wortlaut der Vereinbarung finden Sie unter:',
  ),
  _B.link('https://www.facebook.com/legal/controller_addendum'),
  _B.paragraph(
    'Laut dieser Vereinbarung sind wir für die Erteilung '
    'der Datenschutzinformationen beim Einsatz des Facebook-Tools und für die datenschutzrechtlich '
    'sichere Implementierung des Tools auf unserer Website verantwortlich. Für die Datensicherheit der '
    'Facebook-Produkte ist Facebook verantwortlich. Betroffenenrechte (z. B. Auskunftsersuchen) '
    'hinsichtlich der bei Facebook verarbeiteten Daten können Sie direkt bei Facebook geltend machen. '
    'Wenn Sie die Betroffenenrechte bei uns geltend machen, sind wir verpflichtet, diese an Facebook '
    'weiterzuleiten.',
  ),
  _B.paragraph('Die Datenübertragung in die USA wird auf die Standardvertragsklauseln der EU-Kommission gestützt. Details finden Sie hier:'),
  _B.link('https://www.facebook.com/legal/EU_data_transfer_addendum'),
  _B.link('https://de-de.facebook.com/help/566994660333381'),
  _B.link('https://www.facebook.com/policy.php'),
  _B.paragraph(
    'Das Unternehmen verfügt über eine Zertifizierung nach dem „EU-US Data Privacy Framework“ (DPF). '
    'Der DPF ist ein Übereinkommen zwischen der Europäischen Union und den USA, der die Einhaltung '
    'europäischer Datenschutzstandards bei Datenverarbeitungen in den USA gewährleisten soll. Jedes nach '
    'dem DPF zertifizierte Unternehmen verpflichtet sich, diese Datenschutzstandards einzuhalten. Weitere '
    'Informationen hierzu erhalten Sie vom Anbieter unter folgendem Link:',
  ),
  _B.link('https://www.dataprivacyframework.gov/participant/4452'),
  _B.subheading('Instagram'),
  _B.paragraph(
    'Auf dieser Website sind Funktionen des Dienstes Instagram eingebunden. Diese Funktionen werden '
    'angeboten durch die Meta Platforms Ireland Limited, Merrion Road, Dublin 4, D04 X2K5, Irland.',
  ),
  _B.paragraph(
    'Wenn das Social-Media-Element aktiv ist, wird eine direkte Verbindung zwischen Ihrem Endgerät und '
    'dem Instagram-Server hergestellt. Instagram erhält dadurch Informationen über den Besuch dieser '
    'Website durch Sie.',
  ),
  _B.paragraph(
    'Wenn Sie in Ihrem Instagram-Account eingeloggt sind, können Sie durch Anklicken des Instagram-'
    'Buttons die Inhalte dieser Website mit Ihrem Instagram-Profil verlinken. Dadurch kann Instagram den '
    'Besuch dieser Website Ihrem Benutzerkonto zuordnen. Wir weisen darauf hin, dass wir als Anbieter der '
    'Seiten keine Kenntnis vom Inhalt der übermittelten Daten sowie deren Nutzung durch Instagram '
    'erhalten.',
  ),
  _B.paragraph(
    'Die Nutzung dieses Dienstes erfolgt auf Grundlage Ihrer Einwilligung nach Art. 6 Abs. 1 lit. a DSGVO und '
    '§ 25 Abs. 1 TDDDG. Die Einwilligung ist jederzeit widerrufbar.',
  ),
  _B.paragraph(
    'Soweit mit Hilfe des hier beschriebenen Tools personenbezogene Daten auf unserer Website erfasst '
    'und an Facebook bzw. Instagram weitergeleitet werden, sind wir und die Meta Platforms Ireland '
    'Limited, 4 Grand Canal Square, Grand Canal Harbour, Dublin 2, Irland gemeinsam für diese '
    'Datenverarbeitung verantwortlich (Art. 26 DSGVO). Die gemeinsame Verantwortlichkeit beschränkt sich '
    'dabei ausschließlich auf die Erfassung der Daten und deren Weitergabe an Facebook bzw. Instagram. '
    'Die nach der Weiterleitung erfolgende Verarbeitung durch Facebook bzw. Instagram ist nicht Teil der '
    'gemeinsamen Verantwortung.',
  ),
  _B.paragraph(
    'Die uns gemeinsam obliegenden Verpflichtungen wurden in einer Vereinbarung über gemeinsame '
    'Verarbeitung festgehalten. Den Wortlaut der Vereinbarung finden Sie unter:',
  ),
  _B.link('https://www.facebook.com/legal/controller_addendum'),
  _B.paragraph(
    'Laut dieser Vereinbarung sind wir für die Erteilung '
    'der Datenschutzinformationen beim Einsatz des Facebook- bzw. Instagram-Tools und für die '
    'datenschutzrechtlich sichere Implementierung des Tools auf unserer Website verantwortlich. Für die '
    'Datensicherheit der Facebook bzw. Instagram-Produkte ist Facebook verantwortlich. Betroffenenrechte '
    '(z. B. Auskunftsersuchen) hinsichtlich der bei Facebook bzw. Instagram verarbeiteten Daten können Sie '
    'direkt bei Facebook geltend machen. Wenn Sie die Betroffenenrechte bei uns geltend machen, sind wir '
    'verpflichtet, diese an Facebook weiterzuleiten.',
  ),
  _B.paragraph('Die Datenübertragung in die USA wird auf die Standardvertragsklauseln der EU-Kommission gestützt. Details finden Sie hier:'),
  _B.link('https://www.facebook.com/legal/EU_data_transfer_addendum'),
  _B.link('https://privacycenter.instagram.com/policy/'),
  _B.link('https://de-de.facebook.com/help/566994660333381'),
  _B.paragraph('Weitere Informationen hierzu finden Sie in der Datenschutzerklärung von Instagram:'),
  _B.link('https://privacycenter.instagram.com/policy/'),
  _B.paragraph(
    'Das Unternehmen verfügt über eine Zertifizierung nach dem „EU-US Data Privacy Framework“ (DPF). '
    'Der DPF ist ein Übereinkommen zwischen der Europäischen Union und den USA, der die Einhaltung '
    'europäischer Datenschutzstandards bei Datenverarbeitungen in den USA gewährleisten soll. Jedes nach '
    'dem DPF zertifizierte Unternehmen verpflichtet sich, diese Datenschutzstandards einzuhalten. Weitere '
    'Informationen hierzu erhalten Sie vom Anbieter unter folgendem Link:',
  ),
  _B.link('https://www.dataprivacyframework.gov/participant/4452'),

  _B.heading('6. Plugins und Tools'),
  _B.subheading('Wordfence'),
  _B.paragraph(
    'Wir haben Wordfence auf dieser Website eingebunden. Anbieter ist Defiant, Inc., 800 5th Ave Ste 4100, '
    'Seattle, WA 98104, USA (nachfolgend „Wordfence“).',
  ),
  _B.paragraph(
    'Wordfence dient dem Schutz unserer Website vor unerwünschten Zugriffen oder bösartigen '
    'Cyberattacken. Zu diesem Zweck stellt unsere Website eine dauerhafte Verbindung zu den Servern von '
    'Wordfence her, damit Wordfence seine Datenbanken mit den auf unserer Website getätigten Zugriffen '
    'abgleichen und ggf. blockieren kann.',
  ),
  _B.paragraph(
    'Die Verwendung von Wordfence erfolgt auf Grundlage von Art. 6 Abs. 1 lit. f DSGVO. Der '
    'Websitebetreiber hat ein berechtigtes Interesse an einem möglichst effektiven Schutz seiner Website '
    'vor Cyberattacken.',
  ),
  _B.paragraph(
    'Sofern eine entsprechende Einwilligung abgefragt wurde, erfolgt die Verarbeitung ausschließlich auf '
    'Grundlage von Art. 6 Abs. 1 lit. a DSGVO und § 25 Abs. 1 TDDDG, soweit die Einwilligung die '
    'Speicherung von Cookies oder den Zugriff auf Informationen im Endgerät des Nutzers (z. B. Device-'
    'Fingerprinting) im Sinne des TDDDG umfasst. Die Einwilligung ist jederzeit widerrufbar.',
  ),
  _B.paragraph('Die Datenübertragung in die USA wird auf die Standardvertragsklauseln der EU-Kommission gestützt. Details finden Sie hier:'),
  _B.link('https://www.wordfence.com/help/general-data-protection-regulation/'),
  _B.subheading('Auftragsverarbeitung'),
  _B.paragraph(
    'Wir haben einen Vertrag über Auftragsverarbeitung (AVV) zur Nutzung des oben genannten Dienstes '
    'geschlossen. Hierbei handelt es sich um einen datenschutzrechtlich vorgeschriebenen Vertrag, der '
    'gewährleistet, dass dieser die personenbezogenen Daten unserer Websitebesucher nur nach unseren '
    'Weisungen und unter Einhaltung der DSGVO verarbeitet.',
  ),
  _B.subheading('Quelle:'),
  _B.link('https://www.e-recht24.de'),
]);

const privacyEn = LegalDocument(language: 'en', blocks: [
  _B.title('Privacy Policy'),
  _B.paragraph('www.brovial.de website is owned by Brovial GmbH, which is a data controller of your personal data.'),
  _B.paragraph(
    'We have adopted this Privacy Policy, which determines how we are processing the information '
    'collected by www.brovial.de, which also provides the reasons why we must collect certain personal '
    'data about you. Therefore, you must read this Privacy Policy before using www.brovial.de website.',
  ),
  _B.paragraph('We take care of your personal data and undertake to guarantee its confidentiality and security.'),
  _B.subheading('Personal information we collect:'),
  _B.paragraph(
    'When you visit www.brovial.de, we automatically collect certain information about your device, '
    'including information about your web browser, IP address, time zone, and some of the installed cookies '
    'on your device. Additionally, as you browse the Site, we collect information about the individual web '
    'pages or products you view, what websites or search terms referred you to the Site, and how you '
    'interact with the Site. We refer to this automatically-collected information as “Device Information.” '
    'Moreover, we might collect the personal data you provide to us (including but not limited to Name, '
    'Surname, Address, payment information, etc.) during registration to be able to fulfill the agreement.',
  ),
  _B.subheading('Why do we process your data?'),
  _B.paragraph(
    'Our top priority is customer data security, and, as such, we may process only minimal user data, only as '
    'much as it is absolutely necessary to maintain the website. Information collected automatically is used '
    'only to identify potential cases of abuse and establish statistical information regarding website usage. '
    'This statistical information is not otherwise aggregated in such a way that it would identify any '
    'particular user of the system.',
  ),
  _B.paragraph(
    'You can visit the website without telling us who you are or revealing any information, by which '
    'someone could identify you as a specific, identifiable individual. If, however, you wish to use some of '
    'the website’s features, or you wish to receive our newsletter or provide other details by filling a form, '
    'you may provide personal data to us, such as your email, first name, last name, city of residence, '
    'organization, telephone number. You can choose not to provide us with your personal data, but then '
    'you may not be able to take advantage of some of the website’s features. For example, you won’t be '
    'able to receive our Newsletter or contact us directly from the website. Users who are uncertain about '
    'what information is mandatory are welcome to contact us via info@brovial.de.',
  ),
  _B.subheading('Your rights:'),
  _B.paragraph('If you are a European resident, you have the following rights related to your personal data:'),
  _B.bullets([
    'The right to be informed.',
    'The right of access.',
    'The right to rectification.',
    'The right to erasure.',
    'The right to restrict processing.',
    'The right to data portability.',
    'The right to object.',
    'Rights in relation to automated decision-making and profiling.',
  ]),
  _B.paragraph('If you would like to exercise this right, please contact us through the contact information below.'),
  _B.paragraph(
    'Additionally, if you are a European resident, we note that we are processing your information in order '
    'to fulfill contracts we might have with you (for example, if you make an order through the Site), or '
    'otherwise to pursue our legitimate business interests listed above. Additionally, please note that your '
    'information might be transferred outside of Europe, including Canada and the United States.',
  ),
  _B.subheading('Links to other websites:'),
  _B.paragraph(
    'Our website may contain links to other websites that are not owned or controlled by us. Please be '
    "aware that we are not responsible for such other websites or third parties' privacy practices. We "
    'encourage you to be aware when you leave our website and read the privacy statements of each '
    'website that may collect personal information.',
  ),
  _B.subheading('Information security:'),
  _B.paragraph(
    'We secure information you provide on computer servers in a controlled, secure environment, '
    'protected from unauthorized access, use, or disclosure. We keep reasonable administrative, technical, '
    'and physical safeguards to protect against unauthorized access, use, modification, and personal data '
    'disclosure in its control and custody. However, no data transmission over the Internet or wireless '
    'network can be guaranteed.',
  ),
  _B.subheading('Legal disclosure:'),
  _B.paragraph(
    'We will disclose any information we collect, use or receive if required or permitted by law, such as to '
    'comply with a subpoena or similar legal process, and when we believe in good faith that disclosure is '
    'necessary to protect our rights, protect your safety or the safety of others, investigate fraud, or respond '
    'to a government request.',
  ),
  _B.subheading('Contact information:'),
  _B.paragraph(
    'If you would like to contact us to understand more about this Policy or wish to contact us concerning '
    'any matter relating to individual rights and your Personal Information, you may send an email to '
    'info@brovial.de.',
  ),
]);

const termsEn = LegalDocument(language: 'en', blocks: [
  _B.title('Terms and Conditions'),
  _B.paragraph('Brovial GmbH | Website Terms of Use'),
  _B.heading('1. Scope and acceptance'),
  _B.paragraph(
    'Welcome to Brovial GmbH. These terms govern the use of our website at https://www.brovial.de/. By '
    'using the website, you agree to these terms to the extent legally applicable. If you do not agree, please '
    'discontinue use. These website terms do not replace separate contractual terms for construction or '
    'other paid services.',
  ),
  _B.heading('2. Cookies'),
  _B.paragraph(
    'Our website uses cookies to support its operation and, where permitted, personalize your experience. '
    'Cookies are small files stored on your device by a website. They may help remember preferences and '
    'collect information about website usage.',
  ),
  _B.paragraph(
    'Technically necessary cookies may be used without consent where legally permitted. Optional cookies, '
    'including analytics and marketing cookies, are used only with consent where required. Consent to '
    'necessary cookies does not automatically constitute consent to optional third-party cookies. You may '
    'withdraw your consent at any time through the available cookie settings. Please refer to our Privacy '
    'Policy for further information.',
  ),
  _B.heading('3. Intellectual property and license'),
  _B.paragraph(
    'Unless otherwise stated, Brovial GmbH and/or its licensors own the intellectual property rights in the '
    'material on this website. All rights are reserved. You may access the material for personal use, subject '
    'to applicable law.',
  ),
  _B.paragraph('Without permission, except where permitted by law, you must not:'),
  _B.bullets([
    'Copy or republish website material.',
    'Sell, rent or sublicense website material.',
    'Reproduce or duplicate protected material.',
    'Redistribute protected website content.',
  ]),
  _B.heading('4. User comments'),
  _B.paragraph(
    'Where the website permits users to post comments, those comments represent the views of their '
    'authors, not necessarily those of Brovial GmbH, its agents or affiliates. We do not necessarily review '
    'comments before publication. Responsibility for third-party content is governed by applicable law.',
  ),
  _B.paragraph(
    'We reserve the right to review and remove comments that are unlawful, offensive or otherwise violate '
    'these terms.',
  ),
  _B.paragraph('By posting comments, you confirm that:'),
  _B.bullets([
    'You are entitled to post them and have the necessary permissions.',
    'They do not infringe third-party intellectual property or privacy rights.',
    'They do not contain defamatory, unlawful or otherwise prohibited material.',
    'They are not used for unauthorized advertising or unlawful activity.',
  ]),
  _B.paragraph(
    'You grant Brovial GmbH a non-exclusive license to reproduce, display and edit your comments as '
    'reasonably necessary to operate and moderate the website, subject to applicable law.',
  ),
  _B.heading('5. Hyperlinking to our content'),
  _B.paragraph(
    'Government agencies, search engines, news organizations, online directories and other legitimate '
    'organizations may link to our publicly accessible website in accordance with applicable law. Links must '
    'not be misleading, falsely imply sponsorship or endorsement, or infringe third-party rights.',
  ),
  _B.paragraph(
    'Other organizations, including consumer information services, community sites, charities, internet '
    'portals, professional firms, educational institutions and trade associations, may contact us regarding '
    'proposed links. We may assess requests based on their context, relevance and potential impact on our '
    'reputation.',
  ),
  _B.paragraph(
    'For link requests, email info@brovial.de with your name, organization, contact details, website URL and '
    'the proposed linking and destination URLs.',
  ),
  _B.paragraph(
    'Links may use our company name, the relevant URL or an accurate description of the linked content. '
    'Use of the Brovial logo or other protected artwork requires permission unless otherwise permitted by '
    'law.',
  ),
  _B.heading('6. External content and links'),
  _B.paragraph(
    'Brovial GmbH is not responsible for the content of third-party websites merely because they link to our '
    'website or are linked from it. Responsibility is determined by applicable law. Links must not be used in a '
    'manner that infringes third-party rights or promotes unlawful activity.',
  ),
  _B.paragraph(
    'If you identify an unlawful or offensive link on our website, please contact us. We will assess the report '
    'and take action where appropriate or legally required.',
  ),
  _B.heading('7. Reservation of rights'),
  _B.paragraph(
    'We reserve the right to request removal of links where there is a legitimate legal basis. We may update '
    'these website terms and linking guidelines from time to time, subject to applicable law. Changes do not '
    'automatically amend existing contracts.',
  ),
  _B.heading('8. Website availability and liability'),
  _B.paragraph(
    'We aim to provide accurate and up-to-date information, but cannot guarantee uninterrupted website '
    'availability or that all information is complete and current. Website information does not constitute a '
    'binding offer unless expressly stated otherwise.',
  ),
  _B.paragraph(
    'Nothing in these terms limits or excludes liability for intent, gross negligence, fraud, injury to life, body '
    'or health, or any other liability that cannot lawfully be limited or excluded. For ordinary negligence, '
    'liability for breach of essential contractual obligations may be limited to foreseeable damage typical of '
    'the contract, to the extent permitted by law. Mandatory statutory rights, including consumer rights, '
    'remain unaffected.',
  ),
  _B.heading('9. Contact'),
  _B.lines([
    'Brovial GmbH',
    'Westbahnhof 5',
    '38118 Braunschweig, Germany',
    'Managing Director: Omar Taradeh',
    'Phone: +49 1520 8276840',
    'Email: info@brovial.de',
    'Website: https://www.brovial.de/',
  ]),
]);
