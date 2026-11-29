// Je, Wajua? — 100 Scripture-reviewed offline discoveries.
// References and key factual statements checked against bible.json
// uploaded on 2026-11-23. Discovery explanations are paraphrases, not Bible quotations.
// Only the discovery library changes; notification/navigation services stay untouched.

class JeWajuaReference {
  const JeWajuaReference({
    required this.bookName,
    required this.chapterNumber,
    required this.chapterCount,
    required this.verseNumber,
  });
  final String bookName;
  final int chapterNumber;
  final int chapterCount;
  final int verseNumber;

  String get display => '$bookName $chapterNumber:$verseNumber';
}

class JeWajuaDiscovery {
  const JeWajuaDiscovery({
    required this.id,
    required this.category,
    required this.headline,
    required this.fact,
    required this.moreDetail,
    required this.references,
  });
  final String id;
  final String category;
  final String headline;
  final String fact;
  final String moreDetail;
  final List<JeWajuaReference> references;
}

class JeWajuaDiscoveryService {
  JeWajuaDiscoveryService._();

  static const List<JeWajuaDiscovery> discoveries = [
    JeWajuaDiscovery(
      id: 'jw-0001',
      category: 'Watu wa Biblia',
      headline: 'Henoko alikwenda pamoja na Mungu',
      fact: 'Henoko alikwenda pamoja na Mungu, naye Mungu akamtwaa.',
      moreDetail: 'Waebrania 11:5 inahusisha kutwaliwa kwake na imani.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 5,
          chapterCount: 50,
          verseNumber: 24,
        ),
        JeWajuaReference(
          bookName: 'Waebrania',
          chapterNumber: 11,
          chapterCount: 13,
          verseNumber: 5,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0002',
      category: 'Watu wa Biblia',
      headline: 'Methusela aliishi miaka 969',
      fact:
          'Methusela aliishi miaka 969 kulingana na taarifa ya ukoo katika Mwanzo.',
      moreDetail: 'Mwanzo 5 inaeleza vizazi vilivyotangulia gharika.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 5,
          chapterCount: 50,
          verseNumber: 27,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0003',
      category: 'Watu wa Biblia',
      headline: 'Nuhu alipata neema machoni pa Mungu',
      fact: 'Nuhu alipata neema machoni pa BWANA katika kizazi chake.',
      moreDetail: 'Mwanzo inaeleza namna Nuhu alivyoagizwa kujenga safina.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 6,
          chapterCount: 50,
          verseNumber: 8,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0004',
      category: 'Watu wa Biblia',
      headline: 'Abramu aliitwa aondoke nyumbani kwake',
      fact:
          'Mungu alimwambia Abramu atoke katika nchi yake na kwenda nchi atakayoonyeshwa.',
      moreDetail:
          'Mwanzo 12:2 inaongeza ahadi kwamba Mungu atamfanya kuwa taifa kubwa na kumbariki.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 12,
          chapterCount: 50,
          verseNumber: 1,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 12,
          chapterCount: 50,
          verseNumber: 2,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0005',
      category: 'Watu wa Biblia',
      headline: 'Isaka alipata jina linalohusiana na kicheko',
      fact:
          'Ibrahimu alimwita mwanawe Isaka, jina linalohusishwa na kicheko katika simulizi.',
      moreDetail: 'Sara alizungumzia furaha ya kujifungua kwake.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 21,
          chapterCount: 50,
          verseNumber: 3,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 21,
          chapterCount: 50,
          verseNumber: 6,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0006',
      category: 'Watu wa Biblia',
      headline: 'Yakobo aliitwa Israeli',
      fact:
          'Jina la Yakobo lilibadilishwa kuwa Israeli baada ya kupambana usiku.',
      moreDetail:
          'Tukio la pambano hilo linaelezwa katika Mwanzo 32:24–28; mstari wa 28 unataja jina Israeli.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 32,
          chapterCount: 50,
          verseNumber: 28,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 32,
          chapterCount: 50,
          verseNumber: 24,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0007',
      category: 'Watu wa Biblia',
      headline: 'Yusufu alitafsiri ndoto za Farao',
      fact:
          'Yusufu alieleza maana ya miaka saba ya shibe na miaka saba ya njaa.',
      moreDetail:
          'Baadaye Farao alimweka Yusufu awe juu ya nchi yote ya Misri.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 41,
          chapterCount: 50,
          verseNumber: 29,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 41,
          chapterCount: 50,
          verseNumber: 30,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 41,
          chapterCount: 50,
          verseNumber: 41,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0008',
      category: 'Watu wa Biblia',
      headline: 'Musa alilelewa katika nyumba ya binti Farao',
      fact: 'Binti Farao alimchukua mtoto Musa awe mwana kwake.',
      moreDetail: 'Jina Musa linahusishwa na kutolewa kwake majini.',
      references: [
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 2,
          chapterCount: 40,
          verseNumber: 10,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0009',
      category: 'Watu wa Biblia',
      headline: 'Yoshua alikuwa mrithi wa Musa',
      fact: 'BWANA alimwambia Yoshua awe hodari na mwenye moyo mkuu.',
      moreDetail: 'Alipewa jukumu la kuwaongoza watu kuvuka Yordani.',
      references: [
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 1,
          chapterCount: 24,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 1,
          chapterCount: 24,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0010',
      category: 'Watu wa Biblia',
      headline: 'Debora alikuwa mwamuzi wa Israeli',
      fact: 'Debora, nabii mwanamke, alikuwa akiwaamua wana wa Israeli.',
      moreDetail: 'Alikaa chini ya mtende na watu walimwendea kwa hukumu.',
      references: [
        JeWajuaReference(
          bookName: 'Waamuzi',
          chapterNumber: 4,
          chapterCount: 21,
          verseNumber: 4,
        ),
        JeWajuaReference(
          bookName: 'Waamuzi',
          chapterNumber: 4,
          chapterCount: 21,
          verseNumber: 5,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0011',
      category: 'Watu wa Biblia',
      headline: 'Gideoni aliitwa shujaa hodari',
      fact: 'Malaika wa BWANA alimwita Gideoni shujaa hodari.',
      moreDetail: 'Gideoni alikuwa anapepeta ngano katika shinikizo la divai.',
      references: [
        JeWajuaReference(
          bookName: 'Waamuzi',
          chapterNumber: 6,
          chapterCount: 21,
          verseNumber: 12,
        ),
        JeWajuaReference(
          bookName: 'Waamuzi',
          chapterNumber: 6,
          chapterCount: 21,
          verseNumber: 11,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0012',
      category: 'Watu wa Biblia',
      headline: 'Ruthu alikataa kumuacha Naomi',
      fact:
          'Ruthu aliamua kuandamana na Naomi na kukubali watu wake na Mungu wake.',
      moreDetail: 'Uaminifu wake unaonekana katika maneno yake kwa Naomi.',
      references: [
        JeWajuaReference(
          bookName: 'Ruthu',
          chapterNumber: 1,
          chapterCount: 4,
          verseNumber: 16,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0013',
      category: 'Watu wa Biblia',
      headline: 'Hana aliomba kwa uchungu wa moyo',
      fact: 'Hana aliomba kwa BWANA huku akilia sana.',
      moreDetail: 'Baadaye alimwita mwanawe Samweli.',
      references: [
        JeWajuaReference(
          bookName: '1 Samweli',
          chapterNumber: 1,
          chapterCount: 31,
          verseNumber: 10,
        ),
        JeWajuaReference(
          bookName: '1 Samweli',
          chapterNumber: 1,
          chapterCount: 31,
          verseNumber: 20,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0014',
      category: 'Watu wa Biblia',
      headline: 'Daudi alikuwa mchungaji kabla ya kuwa mfalme',
      fact:
          'Daudi alizungumzia kuwalinda kondoo wa baba yake dhidi ya simba na dubu.',
      moreDetail: 'Alitumia uzoefu huo kueleza ujasiri wake mbele ya Goliathi.',
      references: [
        JeWajuaReference(
          bookName: '1 Samweli',
          chapterNumber: 17,
          chapterCount: 31,
          verseNumber: 34,
        ),
        JeWajuaReference(
          bookName: '1 Samweli',
          chapterNumber: 17,
          chapterCount: 31,
          verseNumber: 36,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0015',
      category: 'Watu wa Biblia',
      headline: 'Sulemani aliomba hekima',
      fact: 'Sulemani alimwomba Mungu moyo wa kuelewa ili awaamue watu.',
      moreDetail: 'Mungu alifurahishwa na ombi hilo.',
      references: [
        JeWajuaReference(
          bookName: '1 Wafalme',
          chapterNumber: 3,
          chapterCount: 22,
          verseNumber: 9,
        ),
        JeWajuaReference(
          bookName: '1 Wafalme',
          chapterNumber: 3,
          chapterCount: 22,
          verseNumber: 10,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0016',
      category: 'Watu wa Biblia',
      headline: 'Eliya alilishwa na kunguru',
      fact:
          'Kunguru walimletea Eliya chakula akiwa karibu na kijito cha Kerithi.',
      moreDetail:
          'Kwa muda huo, Eliya alipokea mkate na nyama asubuhi na jioni, na akanywa maji ya kijito.',
      references: [
        JeWajuaReference(
          bookName: '1 Wafalme',
          chapterNumber: 17,
          chapterCount: 22,
          verseNumber: 6,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0017',
      category: 'Watu wa Biblia',
      headline: 'Elisha aliomba kuona kwa mtumishi wake',
      fact: 'Elisha aliomba macho ya mtumishi wake yafunguliwe ili aone.',
      moreDetail: 'Mtumishi aliona mlima umejaa farasi na magari ya moto.',
      references: [
        JeWajuaReference(
          bookName: '2 Wafalme',
          chapterNumber: 6,
          chapterCount: 25,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0018',
      category: 'Watu wa Biblia',
      headline: 'Naamani alioga Yordani mara saba',
      fact: 'Naamani alizama ndani ya Yordani mara saba kama alivyoelekezwa.',
      moreDetail: 'Alipona ugonjwa wa ukoma baada ya kutii.',
      references: [
        JeWajuaReference(
          bookName: '2 Wafalme',
          chapterNumber: 5,
          chapterCount: 25,
          verseNumber: 14,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0019',
      category: 'Watu wa Biblia',
      headline: 'Danieli aliendelea kuomba',
      fact:
          'Danieli aliomba mara tatu kwa siku hata baada ya amri iliyokataza.',
      moreDetail: 'Alifungua madirisha kuelekea Yerusalemu.',
      references: [
        JeWajuaReference(
          bookName: 'Danieli',
          chapterNumber: 6,
          chapterCount: 12,
          verseNumber: 10,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0020',
      category: 'Watu wa Biblia',
      headline: 'Yona alikaa ndani ya samaki mkubwa',
      fact: 'Yona alikuwa tumboni mwa samaki mkubwa siku tatu mchana na usiku.',
      moreDetail: 'Kutoka humo alisali kwa BWANA.',
      references: [
        JeWajuaReference(
          bookName: 'Yona',
          chapterNumber: 1,
          chapterCount: 4,
          verseNumber: 17,
        ),
        JeWajuaReference(
          bookName: 'Yona',
          chapterNumber: 2,
          chapterCount: 4,
          verseNumber: 1,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0021',
      category: 'Matukio ya Biblia',
      headline: 'Mungu aliona nuru kuwa njema',
      fact: 'Katika simulizi la uumbaji, Mungu aliiona nuru kuwa njema.',
      moreDetail: 'Mungu aliitenga nuru na giza.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 1,
          chapterCount: 50,
          verseNumber: 4,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0022',
      category: 'Matukio ya Biblia',
      headline: 'Mungu alipumzika siku ya saba',
      fact:
          'Mwanzo inasema Mungu alipumzika siku ya saba kutoka katika kazi yake yote aliyoifanya.',
      moreDetail: 'Siku hiyo ilibarikiwa na kutakaswa.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 2,
          chapterCount: 50,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 2,
          chapterCount: 50,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0023',
      category: 'Matukio ya Biblia',
      headline: 'Upinde wa mvua ulikuwa ishara ya agano',
      fact: 'Mungu aliweka upinde mawinguni kuwa ishara ya agano.',
      moreDetail:
          'Ahadi hiyo ilihusishwa na kutorudia gharika ya kuangamiza kila kilicho hai.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 9,
          chapterCount: 50,
          verseNumber: 13,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 9,
          chapterCount: 50,
          verseNumber: 15,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0024',
      category: 'Matukio ya Biblia',
      headline: 'Lugha za Babeli zilichanganywa',
      fact:
          'BWANA alichanganya lugha ya watu waliokuwa wanajenga mji na mnara.',
      moreDetail: 'Watu walitawanyika katika nchi mbalimbali.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 11,
          chapterCount: 50,
          verseNumber: 7,
        ),
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 11,
          chapterCount: 50,
          verseNumber: 8,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0025',
      category: 'Matukio ya Biblia',
      headline: 'Fimbo ya Musa iligeuka nyoka',
      fact: 'Musa alipotupa fimbo yake chini ikawa nyoka.',
      moreDetail: 'Ilikuwa moja ya ishara alizoonyeshwa Musa.',
      references: [
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 4,
          chapterCount: 40,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0026',
      category: 'Matukio ya Biblia',
      headline: 'Israeli walipita katika nchi kavu baharini',
      fact:
          'Bahari iligawanyika na Waisraeli wakapita katikati yake katika nchi kavu.',
      moreDetail: 'Maji yalikuwa kama ukuta upande wa kulia na kushoto.',
      references: [
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 14,
          chapterCount: 40,
          verseNumber: 22,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0027',
      category: 'Matukio ya Biblia',
      headline: 'Mana ilishuka jangwani',
      fact: 'Waisraeli walipewa chakula kilichoitwa mana.',
      moreDetail: 'Walijiuliza ni nini walipokiona mara ya kwanza.',
      references: [
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 16,
          chapterCount: 40,
          verseNumber: 15,
        ),
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 16,
          chapterCount: 40,
          verseNumber: 31,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0028',
      category: 'Matukio ya Biblia',
      headline: 'Amri Kumi zilitolewa kwenye Mlima Sinai',
      fact:
          'Mungu alinena maneno yaliyoanzisha amri, akisema watu wasiwe na miungu mingine mbele yake.',
      moreDetail:
          'Kutoka 19:20 inataja BWANA kushuka juu ya Mlima Sinai kabla ya kutolewa kwa amri katika sura ya 20.',
      references: [
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 20,
          chapterCount: 40,
          verseNumber: 1,
        ),
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 20,
          chapterCount: 40,
          verseNumber: 3,
        ),
        JeWajuaReference(
          bookName: 'Kutoka',
          chapterNumber: 19,
          chapterCount: 40,
          verseNumber: 20,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0029',
      category: 'Matukio ya Biblia',
      headline: 'Yordani ilisimama ili watu wavuke',
      fact: 'Maji ya Yordani yalisimama, na watu wakavuka katika nchi kavu.',
      moreDetail: 'Makuhani walibeba sanduku la agano mbele ya watu.',
      references: [
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 3,
          chapterCount: 24,
          verseNumber: 16,
        ),
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 3,
          chapterCount: 24,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0030',
      category: 'Matukio ya Biblia',
      headline: 'Kuta za Yeriko zilianguka',
      fact:
          'Watu walipopiga kelele baada ya tarumbeta, ukuta wa Yeriko ulianguka.',
      moreDetail: 'Simulizi linaeleza kuuzunguka mji kwa siku kadhaa.',
      references: [
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 6,
          chapterCount: 24,
          verseNumber: 20,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0031',
      category: 'Matukio ya Biblia',
      headline: 'Jua lilisimama katika simulizi la Yoshua',
      fact: 'Yoshua aliomba jua lisimame, na simulizi linasema jua lilisimama.',
      moreDetail: 'Tukio hilo limeandikwa katika vita vilivyohusisha Gibeoni.',
      references: [
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 10,
          chapterCount: 24,
          verseNumber: 12,
        ),
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 10,
          chapterCount: 24,
          verseNumber: 13,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0032',
      category: 'Matukio ya Biblia',
      headline: 'Sanduku la agano lilivuka Yordani',
      fact:
          'Makuhani waliobeba sanduku la agano walisimama katikati ya Yordani.',
      moreDetail: 'Watu wote walivuka mpaka tukio hilo likakamilika.',
      references: [
        JeWajuaReference(
          bookName: 'Yoshua',
          chapterNumber: 3,
          chapterCount: 24,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0033',
      category: 'Matukio ya Biblia',
      headline: 'Daudi alimshinda Goliathi kwa kombeo',
      fact: 'Daudi alimshinda Goliathi kwa jiwe na kombeo.',
      moreDetail: 'Simulizi linasema hakuwa na upanga mkononi mwake.',
      references: [
        JeWajuaReference(
          bookName: '1 Samweli',
          chapterNumber: 17,
          chapterCount: 31,
          verseNumber: 50,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0034',
      category: 'Matukio ya Biblia',
      headline: 'Moto ulishuka kwenye madhabahu ya Eliya',
      fact: 'Moto wa BWANA uliteketeza sadaka katika tukio la Mlima Karmeli.',
      moreDetail: 'Watu walipoona walikiri kwamba BWANA ndiye Mungu.',
      references: [
        JeWajuaReference(
          bookName: '1 Wafalme',
          chapterNumber: 18,
          chapterCount: 22,
          verseNumber: 38,
        ),
        JeWajuaReference(
          bookName: '1 Wafalme',
          chapterNumber: 18,
          chapterCount: 22,
          verseNumber: 39,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0035',
      category: 'Matukio ya Biblia',
      headline: 'Mjane alikuwa na mafuta yasiyokoma kwa muda',
      fact:
          'Elisha alimwambia mjane akusanye vyombo, kisha mafuta yakajaa vyombo.',
      moreDetail: 'Mafuta yalisimama vyombo vilipokwisha.',
      references: [
        JeWajuaReference(
          bookName: '2 Wafalme',
          chapterNumber: 4,
          chapterCount: 25,
          verseNumber: 6,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0036',
      category: 'Matukio ya Biblia',
      headline: 'Samaki mkubwa alimtapika Yona',
      fact: 'BWANA alimwambia samaki amtape Yona nchi kavu.',
      moreDetail: 'Tukio hilo lilitangulia wito wa Yona kwenda Ninawi tena.',
      references: [
        JeWajuaReference(
          bookName: 'Yona',
          chapterNumber: 2,
          chapterCount: 4,
          verseNumber: 10,
        ),
        JeWajuaReference(
          bookName: 'Yona',
          chapterNumber: 3,
          chapterCount: 4,
          verseNumber: 1,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0037',
      category: 'Matukio ya Biblia',
      headline: 'Kuta za Yerusalemu zilijengwa kwa siku 52',
      fact:
          'Nehemia anaandika kwamba ukuta ulikamilika kwa siku hamsini na mbili.',
      moreDetail:
          'Watu wa mataifa walipoona walitambua kazi hiyo imefanyika kwa msaada wa Mungu.',
      references: [
        JeWajuaReference(
          bookName: 'Nehemia',
          chapterNumber: 6,
          chapterCount: 13,
          verseNumber: 15,
        ),
        JeWajuaReference(
          bookName: 'Nehemia',
          chapterNumber: 6,
          chapterCount: 13,
          verseNumber: 16,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0038',
      category: 'Matukio ya Biblia',
      headline: 'Tanuru lilikuwa limewashwa sana',
      fact:
          'Mfalme aliamuru tanuru liwashwe zaidi kabla ya kuwatupa vijana watatu.',
      moreDetail: 'Danieli sura ya 3 inasimulia kuokolewa kwao.',
      references: [
        JeWajuaReference(
          bookName: 'Danieli',
          chapterNumber: 3,
          chapterCount: 12,
          verseNumber: 19,
        ),
        JeWajuaReference(
          bookName: 'Danieli',
          chapterNumber: 3,
          chapterCount: 12,
          verseNumber: 25,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0039',
      category: 'Matukio ya Biblia',
      headline: 'Danieli alitoka katika tundu la simba salama',
      fact:
          'Danieli alitolewa tunduni bila jeraha kwa sababu alimtegemea Mungu.',
      moreDetail: 'Mfalme aliagiza atolewe baada ya usiku huo.',
      references: [
        JeWajuaReference(
          bookName: 'Danieli',
          chapterNumber: 6,
          chapterCount: 12,
          verseNumber: 23,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0040',
      category: 'Matukio ya Biblia',
      headline: 'Ngazi ilionekana katika ndoto ya Yakobo',
      fact: 'Yakobo aliota ngazi iliyosimama duniani na kufika mbinguni.',
      moreDetail: 'Malaika wa Mungu walikuwa wakipanda na kushuka.',
      references: [
        JeWajuaReference(
          bookName: 'Mwanzo',
          chapterNumber: 28,
          chapterCount: 50,
          verseNumber: 12,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0041',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alizaliwa Bethlehemu',
      fact: 'Mathayo anaeleza Yesu alizaliwa Bethlehemu ya Uyahudi.',
      moreDetail:
          'Mamajusi walifika Yerusalemu wakimtafuta mfalme wa Wayahudi.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 1,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 2,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0042',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alibatizwa katika Yordani',
      fact: 'Yesu alikwenda kwa Yohana ili abatizwe.',
      moreDetail:
          'Baada ya ubatizo sauti kutoka mbinguni ilisema juu ya Mwana mpendwa.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 3,
          chapterCount: 28,
          verseNumber: 13,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 3,
          chapterCount: 28,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0043',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alifunga siku arobaini',
      fact: 'Yesu alifunga siku arobaini mchana na usiku jangwani.',
      moreDetail:
          'Mathayo 4:1–2 inaweka kufunga kwake ndani ya simulizi la kujaribiwa kwake jangwani.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 4,
          chapterCount: 28,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 4,
          chapterCount: 28,
          verseNumber: 1,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0044',
      category: 'Maisha ya Yesu',
      headline: 'Yesu aliwaita wavuvi wamfuate',
      fact: 'Yesu aliwaita Simoni Petro na Andrea wamfuate.',
      moreDetail: 'Aliwaambia atawafanya kuwa wavuvi wa watu.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 4,
          chapterCount: 28,
          verseNumber: 18,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 4,
          chapterCount: 28,
          verseNumber: 19,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0045',
      category: 'Maisha ya Yesu',
      headline: 'Yesu aliwafundisha watu mlimani',
      fact:
          'Mathayo anasimulia Yesu akipanda mlimani na kuanza kuwafundisha wanafunzi.',
      moreDetail:
          'Mafundisho yaliyoanza hapo yanaendelea hadi sura ya 6, ambamo Yesu anafundisha pia kuhusu sala.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 1,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 6,
          chapterCount: 28,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0046',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alifundisha Sala ya Bwana',
      fact: 'Yesu aliwafundisha wanafunzi namna ya kuomba.',
      moreDetail:
          'Sala hiyo inaanza kwa kumwita Mungu Baba yetu aliye mbinguni.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 6,
          chapterCount: 28,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0047',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alituliza dhoruba',
      fact: 'Yesu alikemea pepo na bahari, pakawa shwari kuu.',
      moreDetail: 'Wanafunzi walistaajabu utii wa upepo na bahari.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 8,
          chapterCount: 28,
          verseNumber: 26,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 8,
          chapterCount: 28,
          verseNumber: 27,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0048',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alimwita Mathayo',
      fact: 'Yesu alimwona Mathayo ameketi forodhani na kumwambia amfuate.',
      moreDetail: 'Mathayo akaondoka na kumfuata.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 9,
          chapterCount: 28,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0049',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alilisha maelfu kwa mikate mitano',
      fact: 'Yesu alitumia mikate mitano na samaki wawili kulisha umati.',
      moreDetail: 'Baada ya kula walikusanya makombo vikapu kumi na viwili.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 14,
          chapterCount: 28,
          verseNumber: 17,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 14,
          chapterCount: 28,
          verseNumber: 20,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0050',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alitembea juu ya maji',
      fact: 'Yesu aliwajia wanafunzi akitembea juu ya bahari.',
      moreDetail:
          'Petro naye alitoka chomboni na kutembea juu ya maji kwa muda.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 14,
          chapterCount: 28,
          verseNumber: 25,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 14,
          chapterCount: 28,
          verseNumber: 29,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0051',
      category: 'Maisha ya Yesu',
      headline: 'Petro alimkiri Yesu kuwa Kristo',
      fact: 'Petro alisema Yesu ndiye Kristo, Mwana wa Mungu aliye hai.',
      moreDetail: 'Yesu alimjibu kuhusu ufunuo alioupata kutoka kwa Baba.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 16,
          chapterCount: 28,
          verseNumber: 16,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 16,
          chapterCount: 28,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0052',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alibadilika sura mlimani',
      fact: 'Uso wa Yesu ulingaa kama jua na mavazi yake yakawa meupe.',
      moreDetail: 'Musa na Eliya walionekana wakizungumza naye.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 17,
          chapterCount: 28,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 17,
          chapterCount: 28,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0053',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alikaribisha watoto',
      fact: 'Yesu aliwaambia wanafunzi wasiwazuie watoto kuja kwake.',
      moreDetail: 'Aliwaambia ufalme wa mbinguni ni wa walio mfano wao.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 19,
          chapterCount: 28,
          verseNumber: 14,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0054',
      category: 'Maisha ya Yesu',
      headline: 'Yesu aliingia Yerusalemu akiwa juu ya punda',
      fact: 'Yesu aliingia mjini, na watu wakatandika mavazi barabarani.',
      moreDetail: 'Umati ulimshangilia kwa maneno ya sifa.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 21,
          chapterCount: 28,
          verseNumber: 7,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 21,
          chapterCount: 28,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0055',
      category: 'Maisha ya Yesu',
      headline: 'Yesu aliwaosha wanafunzi miguu',
      fact: 'Yesu alichukua kitambaa na kuanza kuwaosha wanafunzi miguu.',
      moreDetail: 'Aliwaeleza kwamba amewapa kielelezo.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 13,
          chapterCount: 21,
          verseNumber: 5,
        ),
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 13,
          chapterCount: 21,
          verseNumber: 15,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0056',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alimfariji Martha',
      fact: 'Yesu alimwambia Martha kwamba yeye ndiye ufufuo na uzima.',
      moreDetail:
          'Maneno hayo aliyazungumza katika mazungumzo na Martha baada ya kifo cha ndugu yake Lazaro.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 11,
          chapterCount: 21,
          verseNumber: 25,
        ),
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 11,
          chapterCount: 21,
          verseNumber: 21,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0057',
      category: 'Maisha ya Yesu',
      headline: 'Lazaro alitoka kaburini',
      fact: 'Yesu alimwita Lazaro atoke nje ya kaburi, naye akatoka.',
      moreDetail: 'Baada ya hapo Yesu aliamuru afunguliwe sanda.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 11,
          chapterCount: 21,
          verseNumber: 43,
        ),
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 11,
          chapterCount: 21,
          verseNumber: 44,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0058',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alilia',
      fact: 'Katika simulizi la Lazaro, Injili ya Yohana inasema Yesu alilia.',
      moreDetail:
          'Mstari huu mfupi unaeleza Yesu kulia katika simulizi la Lazaro.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 11,
          chapterCount: 21,
          verseNumber: 35,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0059',
      category: 'Maisha ya Yesu',
      headline: 'Yesu alimwambia Maria jina lake baada ya kufufuka',
      fact: 'Maria Magdalene alimtambua Yesu alipomwita kwa jina lake.',
      moreDetail: 'Simulizi hilo linafuata kugunduliwa kwa kaburi tupu.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 20,
          chapterCount: 21,
          verseNumber: 16,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0060',
      category: 'Maisha ya Yesu',
      headline: 'Yesu aliwatokea wanafunzi baada ya kufufuka',
      fact: 'Yesu alisimama katikati ya wanafunzi na kuwaambia amani iwe kwao.',
      moreDetail: 'Aliwaonyesha mikono na ubavu wake.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 20,
          chapterCount: 21,
          verseNumber: 19,
        ),
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 20,
          chapterCount: 21,
          verseNumber: 20,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0061',
      category: 'Mafundisho ya Yesu',
      headline: 'Heri wenye rehema',
      fact: 'Yesu alisema wenye rehema wana heri kwa kuwa watapata rehema.',
      moreDetail: 'Ni mojawapo ya heri katika Mahubiri ya Mlimani.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 7,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0062',
      category: 'Mafundisho ya Yesu',
      headline: 'Heri wapatanishi',
      fact: 'Yesu aliwaita wapatanishi wenye heri.',
      moreDetail: 'Alisema kwamba wapatanishi wataitwa watoto wa Mungu.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 9,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0063',
      category: 'Mafundisho ya Yesu',
      headline: 'Watu wawe nuru ya ulimwengu',
      fact: 'Yesu aliwaambia wafuasi wake wao ni nuru ya ulimwengu.',
      moreDetail: 'Alisema nuru yao iangaze mbele ya watu.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 14,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 16,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0064',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha kupenda adui',
      fact:
          'Yesu aliwaambia wasikilizaji wawapende adui zao na kuwaombea wanaowaudhi.',
      moreDetail: 'Fundisho hili limo katika Mahubiri ya Mlimani.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 5,
          chapterCount: 28,
          verseNumber: 44,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0065',
      category: 'Mafundisho ya Yesu',
      headline: 'Hazina ya moyo inaelekeza moyo',
      fact:
          'Yesu alisema mahali palipo na hazina ya mtu ndipo ulipo moyo wake.',
      moreDetail:
          'Fundisho hilo linatokea katika maelekezo juu ya hazina mbinguni.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 6,
          chapterCount: 28,
          verseNumber: 21,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0066',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha kutafuta kwanza ufalme',
      fact:
          'Yesu aliwaambia watu watafute kwanza ufalme wa Mungu na haki yake.',
      moreDetail: 'Fundisho hilo linafuata maelekezo ya kutokuwa na wasiwasi.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 6,
          chapterCount: 28,
          verseNumber: 33,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0067',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha mlango mwembamba',
      fact: 'Yesu alizungumzia kuingia kwa mlango mwembamba.',
      moreDetail: 'Alilinganisha njia iendayo uzimani na njia pana.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 7,
          chapterCount: 28,
          verseNumber: 13,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 7,
          chapterCount: 28,
          verseNumber: 14,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0068',
      category: 'Mafundisho ya Yesu',
      headline: 'Nyumba juu ya mwamba',
      fact:
          'Yesu alimfananisha atendaye maneno yake na mtu aliyejenga nyumba juu ya mwamba.',
      moreDetail: 'Nyumba hiyo ilisimama wakati wa mvua na upepo.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 7,
          chapterCount: 28,
          verseNumber: 24,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 7,
          chapterCount: 28,
          verseNumber: 25,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0069',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alieleza mbegu katika udongo mbalimbali',
      fact:
          'Yesu alitumia mfano wa mpanzi, akieleza mbegu zilizotua mahali tofauti.',
      moreDetail:
          'Mathayo 13:4–8 inaeleza mbegu zilizotua njiani, penye miamba, kwenye miiba, na kwenye udongo mzuri.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 3,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 18,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 4,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 5,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 7,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 8,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0070',
      category: 'Mafundisho ya Yesu',
      headline: 'Ufalme wa mbinguni ulifananishwa na mbegu ya haradali',
      fact: 'Yesu alitumia mbegu ya haradali kuelezea ufalme wa mbinguni.',
      moreDetail: 'Alizungumzia ukuaji wa mbegu hiyo.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 31,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 32,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0071',
      category: 'Mafundisho ya Yesu',
      headline: 'Ufalme ulifananishwa na hazina iliyofichwa',
      fact:
          'Yesu alifananisha ufalme wa mbinguni na hazina iliyofichwa shambani.',
      moreDetail:
          'Mtu aliyeiona aliuza vyote alivyo navyo ili alinunue shamba.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 13,
          chapterCount: 28,
          verseNumber: 44,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0072',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha kusamehe mara nyingi',
      fact: 'Yesu alimjibu Petro kuhusu kusamehe ndugu aliyekosa.',
      moreDetail: 'Jibu lake lilionyesha msamaha usiowekewa kikomo kidogo.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 18,
          chapterCount: 28,
          verseNumber: 21,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 18,
          chapterCount: 28,
          verseNumber: 22,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0073',
      category: 'Mafundisho ya Yesu',
      headline: 'Amri kuu ni kumpenda Mungu',
      fact:
          'Yesu alitaja kumpenda Mungu kwa moyo, nafsi na akili kuwa amri kuu.',
      moreDetail: 'Aliunganisha na kumpenda jirani kama nafsi yako.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 22,
          chapterCount: 28,
          verseNumber: 37,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 22,
          chapterCount: 28,
          verseNumber: 39,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0074',
      category: 'Mafundisho ya Yesu',
      headline: 'Kukesha na kuomba',
      fact:
          'Yesu aliwaambia wanafunzi wake wakeshe na kuomba ili wasiingie majaribuni.',
      moreDetail:
          'Maneno hayo aliyatoa akiwa katika bustani iliyoitwa Gethsemane.',
      references: [
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 26,
          chapterCount: 28,
          verseNumber: 41,
        ),
        JeWajuaReference(
          bookName: 'Mathayo',
          chapterNumber: 26,
          chapterCount: 28,
          verseNumber: 36,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0075',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha kuzaliwa mara ya pili',
      fact:
          'Yesu alimwambia Nikodemo mtu asipozaliwa mara ya pili hawezi kuuona ufalme wa Mungu.',
      moreDetail: 'Mazungumzo hayo yameandikwa katika Yohana 3.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 3,
          chapterCount: 21,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0076',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alijitaja kuwa mkate wa uzima',
      fact: 'Yesu alisema yeye ndiye mkate wa uzima.',
      moreDetail:
          'Alifundisha kwamba anayemwendea hataona njaa, na anayemwamini hataona kiu.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 6,
          chapterCount: 21,
          verseNumber: 35,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0077',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alijitaja kuwa nuru ya ulimwengu',
      fact: 'Yesu alisema yeye ndiye nuru ya ulimwengu.',
      moreDetail: 'Alisema anayemfuata hatakwenda gizani.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 8,
          chapterCount: 21,
          verseNumber: 12,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0078',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alijitaja kuwa mchungaji mwema',
      fact: 'Yesu alisema yeye ndiye mchungaji mwema.',
      moreDetail:
          'Alifundisha kwamba mchungaji mwema huutoa uhai wake kwa ajili ya kondoo.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 10,
          chapterCount: 21,
          verseNumber: 11,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0079',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alijitaja kuwa njia na kweli na uzima',
      fact: 'Yesu alimwambia Tomaso kwamba yeye ndiye njia na kweli na uzima.',
      moreDetail: 'Alisema hakuna anayekuja kwa Baba ila kwa yeye.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 14,
          chapterCount: 21,
          verseNumber: 6,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0080',
      category: 'Mafundisho ya Yesu',
      headline: 'Yesu alifundisha kukaa ndani yake',
      fact:
          'Yesu alitumia mfano wa mzabibu na matawi kueleza kukaa ndani yake.',
      moreDetail: 'Alisema tawi haliwezi kuzaa peke yake.',
      references: [
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 15,
          chapterCount: 21,
          verseNumber: 4,
        ),
        JeWajuaReference(
          bookName: 'Yohana',
          chapterNumber: 15,
          chapterCount: 21,
          verseNumber: 5,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0081',
      category: 'Kanisa la Kwanza',
      headline: 'Roho Mtakatifu alishuka siku ya Pentekoste',
      fact: 'Wanafunzi walijazwa Roho Mtakatifu siku ya Pentekoste.',
      moreDetail:
          'Matendo 2:2–3 pia inaeleza sauti iliyofanana na upepo mkali na ndimi kama za moto.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 1,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 4,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 2,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0082',
      category: 'Kanisa la Kwanza',
      headline: 'Petro alihubiri siku ya Pentekoste',
      fact: 'Petro alisimama pamoja na wale kumi na mmoja na kusema na umati.',
      moreDetail: 'Aliieleza habari ya Yesu na ufufuo wake.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 14,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 32,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0083',
      category: 'Kanisa la Kwanza',
      headline: 'Waamini walishirikiana katika kuvunja mkate',
      fact:
          'Kanisa la kwanza lilidumu katika mafundisho, ushirika, kuumega mkate na sala.',
      moreDetail: 'Maisha yao ya pamoja yanaelezwa katika Matendo 2.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 2,
          chapterCount: 28,
          verseNumber: 42,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0084',
      category: 'Kanisa la Kwanza',
      headline: 'Petro na Yohana walimsaidia kiwete',
      fact:
          'Petro alimwambia mtu aliyekuwa kiwete asimame na kutembea kwa jina la Yesu Kristo.',
      moreDetail: 'Mtu huyo akatembea na kumsifu Mungu.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 3,
          chapterCount: 28,
          verseNumber: 6,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 3,
          chapterCount: 28,
          verseNumber: 8,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0085',
      category: 'Kanisa la Kwanza',
      headline: 'Stefano aliwaombea waliomwua',
      fact:
          'Stefano aliomba Mungu asiwaweke watu dhambi hiyo wakati akipigwa mawe.',
      moreDetail: 'Matendo inaeleza maneno yake ya mwisho.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 7,
          chapterCount: 28,
          verseNumber: 60,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0086',
      category: 'Kanisa la Kwanza',
      headline: 'Sauli alikutana na Yesu njiani',
      fact: 'Sauli alisikia sauti ikimwuliza kwa nini anamtesa.',
      moreDetail:
          'Simulizi linaeleza mwanga uliomzunguka njiani kwenda Dameski.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 9,
          chapterCount: 28,
          verseNumber: 3,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 9,
          chapterCount: 28,
          verseNumber: 4,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0087',
      category: 'Kanisa la Kwanza',
      headline: 'Kornelio alituma watu kwa Petro',
      fact: 'Kornelio aliona maono na akaambiwa amtume mtu kumwita Petro.',
      moreDetail:
          'Matendo 10:3–5 inaeleza maono yaliyomtayarisha kumtuma mtu kwenda kumwita Petro.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 10,
          chapterCount: 28,
          verseNumber: 5,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 10,
          chapterCount: 28,
          verseNumber: 3,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0088',
      category: 'Kanisa la Kwanza',
      headline: 'Petro alitolewa gerezani',
      fact: 'Malaika alimwamsha Petro, na minyororo yake ikaanguka.',
      moreDetail: 'Alipita walinzi hadi kutoka gerezani.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 12,
          chapterCount: 28,
          verseNumber: 7,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 12,
          chapterCount: 28,
          verseNumber: 10,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0089',
      category: 'Kanisa la Kwanza',
      headline: 'Paulo na Sila waliimba gerezani',
      fact: 'Paulo na Sila waliomba na kuimba nyimbo za kumsifu Mungu usiku.',
      moreDetail: 'Wafungwa wengine walikuwa wakiwasikiliza.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 16,
          chapterCount: 28,
          verseNumber: 25,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0090',
      category: 'Kanisa la Kwanza',
      headline: 'Waberoya walichunguza Maandiko',
      fact:
          'Waberoya walilipokea neno kwa moyo na kuchunguza Maandiko kila siku.',
      moreDetail: 'Walichunguza kama mambo waliyofundishwa yalikuwa hivyo.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 17,
          chapterCount: 28,
          verseNumber: 11,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0091',
      category: 'Kanisa la Kwanza',
      headline: 'Lidia alisikiliza ujumbe wa Paulo',
      fact: 'Lidia, muuzaji wa nguo za rangi ya zambarau, alimsikiliza Paulo.',
      moreDetail: 'Bwana aliufungua moyo wake auzingatie ujumbe.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 16,
          chapterCount: 28,
          verseNumber: 14,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0092',
      category: 'Kanisa la Kwanza',
      headline: 'Eutiko alianguka kutoka dirishani',
      fact:
          'Eutiko alipitiwa na usingizi wakati Paulo akiendelea kusema kwa muda mrefu.',
      moreDetail: 'Paulo alishuka na kumkumbatia baada ya kuanguka.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 20,
          chapterCount: 28,
          verseNumber: 9,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 20,
          chapterCount: 28,
          verseNumber: 10,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0093',
      category: 'Kanisa la Kwanza',
      headline: 'Paulo alikumbana na dhoruba baharini',
      fact: 'Safari ya Paulo kuelekea Roma ilikumbwa na dhoruba kali.',
      moreDetail:
          'Matendo 27:1 inaeleza safari ya kwenda Italia; wakati wa dhoruba Paulo aliwatia watu moyo.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 27,
          chapterCount: 28,
          verseNumber: 20,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 27,
          chapterCount: 28,
          verseNumber: 22,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 27,
          chapterCount: 28,
          verseNumber: 1,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0094',
      category: 'Kanisa la Kwanza',
      headline: 'Paulo aliishi miaka miwili akihubiri Roma',
      fact:
          'Matendo inasema Paulo alikaa miaka miwili katika nyumba aliyokodi.',
      moreDetail: 'Alihubiri ufalme wa Mungu na kufundisha kuhusu Yesu Kristo.',
      references: [
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 28,
          chapterCount: 28,
          verseNumber: 30,
        ),
        JeWajuaReference(
          bookName: 'Matendo ya Mitume',
          chapterNumber: 28,
          chapterCount: 28,
          verseNumber: 31,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0095',
      category: 'Kanisa la Kwanza',
      headline: 'Timotheo alijua Maandiko tangu utoto',
      fact:
          'Paulo alimkumbusha Timotheo kwamba ameyajua Maandiko Matakatifu tangu utoto.',
      moreDetail: 'Alisema Maandiko yanaweza kumpa hekima ya wokovu.',
      references: [
        JeWajuaReference(
          bookName: '2 Timotheo',
          chapterNumber: 3,
          chapterCount: 4,
          verseNumber: 15,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0096',
      category: 'Kanisa la Kwanza',
      headline: 'Paulo alihimiza kila kitu kifanyike kwa upendo',
      fact: 'Paulo aliwaambia Wakorintho mambo yao yote yafanyike kwa upendo.',
      moreDetail:
          'Maneno hayo yapo mwishoni mwa waraka wa kwanza kwa Wakorintho.',
      references: [
        JeWajuaReference(
          bookName: '1 Wakorintho',
          chapterNumber: 16,
          chapterCount: 16,
          verseNumber: 14,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0097',
      category: 'Kanisa la Kwanza',
      headline: 'Warumi waliagizwa kutokuwa sawa na dunia',
      fact: 'Paulo aliwaambia waamini wageuzwe kwa kufanywa upya nia zao.',
      moreDetail:
          'Warumi 12 inaunganisha mabadiliko hayo na kupambanua mapenzi ya Mungu.',
      references: [
        JeWajuaReference(
          bookName: 'Warumi',
          chapterNumber: 12,
          chapterCount: 16,
          verseNumber: 2,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0098',
      category: 'Kanisa la Kwanza',
      headline: 'Wagalatia walifundishwa matunda ya Roho',
      fact:
          'Paulo aliorodhesha upendo, furaha, amani na tabia nyingine kama tunda la Roho.',
      moreDetail: 'Orodha hiyo imo katika Wagalatia 5.',
      references: [
        JeWajuaReference(
          bookName: 'Wagalatia',
          chapterNumber: 5,
          chapterCount: 6,
          verseNumber: 22,
        ),
        JeWajuaReference(
          bookName: 'Wagalatia',
          chapterNumber: 5,
          chapterCount: 6,
          verseNumber: 23,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0099',
      category: 'Kanisa la Kwanza',
      headline: 'Waefeso walihimizwa kuvaa silaha za Mungu',
      fact: 'Paulo aliwahimiza waamini kuvaa silaha zote za Mungu.',
      moreDetail:
          'Katika silaha hizo, Paulo anataja kweli, usahihi, imani na wokovu.',
      references: [
        JeWajuaReference(
          bookName: 'Waefeso',
          chapterNumber: 6,
          chapterCount: 6,
          verseNumber: 11,
        ),
        JeWajuaReference(
          bookName: 'Waefeso',
          chapterNumber: 6,
          chapterCount: 6,
          verseNumber: 14,
        ),
        JeWajuaReference(
          bookName: 'Waefeso',
          chapterNumber: 6,
          chapterCount: 6,
          verseNumber: 16,
        ),
        JeWajuaReference(
          bookName: 'Waefeso',
          chapterNumber: 6,
          chapterCount: 6,
          verseNumber: 17,
        ),
      ],
    ),
    JeWajuaDiscovery(
      id: 'jw-0100',
      category: 'Kanisa la Kwanza',
      headline: 'Yohana aliona mbingu mpya na dunia mpya',
      fact: 'Ufunuo wa Yohana unaeleza maono ya mbingu mpya na dunia mpya.',
      moreDetail:
          'Yohana anaeleza kwamba mbingu ya kwanza na dunia ya kwanza zilikuwa zimepita.',
      references: [
        JeWajuaReference(
          bookName: 'Ufunuo wa Yohana',
          chapterNumber: 21,
          chapterCount: 22,
          verseNumber: 1,
        ),
      ],
    ),
  ];

  /// One stable discovery per local calendar date. A cycle lasts 100 days.
  static JeWajuaDiscovery discoveryForDate(DateTime date) {
    final DateTime day = DateTime.utc(date.year, date.month, date.day);
    final int dayIndex = day.difference(DateTime.utc(2026, 1, 1)).inDays;
    final int index = dayIndex % discoveries.length;
    return discoveries[index];
  }
}
