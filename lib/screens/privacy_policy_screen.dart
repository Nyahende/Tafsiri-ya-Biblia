import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});
  static const _background = Color(0xFFFAF9F6);
  static const _brown = Color(0xFF4E342E);
  static const _secondary = Color(0xFF795548);
  static const _gold = Color(0xFFD4A017);
  static const _lightGold = Color(0xFFFFF5D9);
  static const _sections = <(String, List<String>)>[
    (
      "1. Utangulizi",
      [
        "Jifunze Biblia ni programu inayotengenezwa na Michael Nyahende kwa Android na iOS. Sera hii inaeleza taarifa tunazopokea, madhumuni ya kuzitumia, tunapozihifadhi, tunapozishirikisha na namna unavyoweza kutumia haki zako za faragha.",
      ],
    ),
    (
      "2. Taarifa za msanidi",
      [
        "Jina la programu: Jifunze Biblia. Msanidi na mdhibiti wa taarifa: Michael Nyahende. Barua pepe rasmi ya msaada na masuala ya faragha: support@jifunzebiblia.com.",
      ],
    ),
    (
      "3. Taarifa tunazokusanya",
      [
        "Kusoma Biblia, kusikiliza Biblia na Tenzi za Rohoni, na kutazama Mafundisho hakuhitaji akaunti. Akaunti ni ya hiari na inatolewa kwa watu wenye umri wa miaka 18 au zaidi. Ukichagua kujisajili, tunapokea jina kamili, anuani ya barua pepe, nenosiri kwa ajili ya uthibitishaji wa akaunti, na uthibitisho wako kuwa una umri wa miaka 18 au zaidi. Mfumo huunda kumbukumbu za akaunti, uthibitishaji wa barua pepe na vipindi vya kuingia. Nenosiri huhifadhiwa kama thamani iliyochakatwa kwa njia ya hashing, si maandishi yanayosomeka.",
        "Kwa akaunti zilizosajiliwa, tunahifadhi maoni, majibu ya maoni, alama za kupenda na video za Mafundisho zilizohifadhiwa. Huduma zinazotumia intaneti zinaweza kuchakata anwani ya IP, aina ya kifaa au kivinjari, muda na taarifa za maombi ya huduma, pamoja na vitambulisho vya arifa inapohitajika.",
        "Hatuombi jinsia, mkoa wa makazi, tarehe kamili ya kuzaliwa, namba ya simu, mawasiliano ya kifaa au eneo sahihi la GPS kwa usajili.",
      ],
    ),
    (
      "4. Madhumuni ya matumizi ya taarifa",
      [
        "Tunatumia taarifa kuunda na kusimamia akaunti, kuthibitisha barua pepe, kuruhusu kuingia na kurejesha nenosiri, kutoa huduma ambazo umechagua, kuwezesha maoni na kuhifadhi video, kutoa msaada, kulinda huduma dhidi ya matumizi mabaya, na kutimiza wajibu unaotumika kisheria.",
        "Tunachakata taarifa kwa ajili ya kutoa huduma ulizoomba, kwa madhumuni halali ya usalama na uendeshaji, kwa ridhaa inapohitajika, na pale sheria inapotutaka. Matumizi ya Biblia na maoni yanaweza kufichua imani ya kidini. Hatutengenezi wasifu wa imani ya mtumiaji kwa madhumuni ya matangazo, masoko au uuzaji wa taarifa.",
      ],
    ),
    (
      "5. Taarifa zinazohifadhiwa kwenye kifaa",
      [
        "Programu inaweza kuhifadhi kwenye kifaa: sehemu uliyoishia kusoma, mistari ya Biblia uliyohifadhi, mapendeleo ya usomaji na usikilizaji, historia ya sauti na video, nafasi uliyoishia kutazama Mafundisho, faili za sauti zilizopakuliwa, mipangilio ya arifa na nakala za muda za maudhui. Vitambulisho vya kipindi cha kuingia vinaweza kuhifadhiwa kwa njia salama kwenye kifaa.",
        "Historia ya utazamaji na nafasi ya kuendelea kutazama hutumika kwenye kifaa hata bila akaunti. Video zilizohifadhiwa na alama za kupenda zinazohusishwa na akaunti ni tofauti na kumbukumbu hizo za ndani. Nakala za akiba za kifaa zinaweza kutegemea mipangilio ya Android au iOS.",
      ],
    ),
    (
      "6. Huduma za wahusika wengine",
      [
        "Tunatumia watoa huduma wanaotusaidia kutoa na kulinda huduma: Render kwa seva na hifadhidata ya akaunti; Cloudflare, ikiwemo R2 na Stream, kwa usambazaji wa sauti, picha na video; Firebase Cloud Messaging kwa arifa za Mafundisho; Brevo kwa barua za uthibitishaji wa akaunti na urejeshaji wa nenosiri; na Cloudflare Email Routing pamoja na Gmail kwa kupokea na kushughulikia maombi ya msaada.",
        "Watoa huduma wanaweza kuchakata taarifa zinazohitajika kutekeleza huduma zao. Hatuuzi taarifa binafsi wala kuzitumia kwa matangazo yanayolenga watumiaji. Taarifa zinaweza kushughulikiwa nje ya Tanzania kulingana na miundombinu ya watoa huduma; uchakataji na uhamishaji huo unapaswa kufuata masharti ya kisheria yanayotumika. Tunatoa taarifa kwa mamlaka pale tunapotakiwa kisheria.",
      ],
    ),
    (
      "7. Maudhui na maoni ya watumiaji",
      [
        "Unapochapisha maoni au jibu katika Mafundisho, jina lako la akaunti, maoni yako na taarifa za muda wa uchapishaji vinaweza kuonekana kwa watumiaji wengine, hata wasiokuwa na akaunti. Usichapishe nenosiri, anuani ya makazi, namba ya simu, taarifa binafsi za mtu mwingine au taarifa nyeti ambazo hutaki ziwe wazi. Maoni yanaweza kukaguliwa au kuondolewa kwa usalama na uendeshaji wa huduma. Unaposhiriki maudhui kupitia programu nyingine, huduma hiyo pia hufuata sera yake.",
        "Kwa taarifa nyeti unazochagua kuwasilisha, tunazitumia kwa madhumuni ya huduma husika tu, kwa mujibu wa sheria na ridhaa inapohitajika.",
      ],
    ),
    (
      "8. Arifa",
      [
        "Neno la Leo na Je, Wajua? hutumia arifa zinazopangwa kwenye kifaa. Arifa za Mafundisho mapya hutumia Firebase Cloud Messaging, ambayo inaweza kushughulikia kitambulisho cha usakinishaji, tokeni ya arifa na uanachama wa mada ya arifa ili kufikisha ujumbe. Unaweza kudhibiti arifa kupitia mipangilio ya programu inapopatikana na mipangilio ya kifaa. Kuzimwa kwa arifa hakufuti akaunti.",
      ],
    ),
    (
      "9. Usalama wa taarifa",
      [
        "Tunatumia HTTPS kwa mawasiliano ya huduma zetu za intaneti, hashing kwa nywila za akaunti na tokeni zinazotumika kusimamia vipindi vya kuingia. Tunachukua hatua zinazofaa kulinda upatikanaji wa taarifa dhidi ya matumizi yasiyoidhinishwa. Hakuna mfumo wa kielektroniki unaoweza kuhakikisha usalama kamili. Usitume nenosiri au msimbo wa uthibitishaji kupitia barua pepe ya msaada.",
      ],
    ),
    (
      "10. Uhifadhi wa taarifa",
      [
        "Taarifa za akaunti huhifadhiwa wakati akaunti inapotumika na hadi ombi la ufutaji linapotekelezwa. Tokeni na misimbo ya uthibitishaji ina muda wa matumizi uliowekwa na mfumo. Taarifa za mawasiliano ya msaada na kumbukumbu za kiufundi huhifadhiwa kwa muda unaohitajika kushughulikia ombi, kulinda huduma na kutimiza wajibu halali. Nakala za akiba na kumbukumbu za watoa huduma zinaweza kubaki kwa muda wa mzunguko wa uhifadhi unaotumika. Taarifa zinazohitajika kisheria kuhifadhiwa zitatengwa kwa madhumuni hayo na kufutwa pale sababu ya uhifadhi inapokwisha.",
        "Kufuta programu kwenye kifaa hakufuti akaunti au taarifa zilizohifadhiwa kwenye seva.",
      ],
    ),
    (
      "11. Haki za mtumiaji",
      [
        "Unaweza kuomba kupata taarifa zako, kusahihisha taarifa zisizo sahihi, kufuta taarifa binafsi, kupinga au kuomba kikomo cha uchakataji, au kuondoa ridhaa pale uchakataji unapotegemea ridhaa, kwa mujibu wa sheria inayotumika. Kwa maombi hayo, wasiliana nasi kupitia support@jifunzebiblia.com. Tunaweza kuhitaji kuthibitisha utambulisho wako kwa njia inayolingana na ombi. Pia unaweza kuwasilisha malalamiko kwa Tume ya Ulinzi wa Taarifa Binafsi ya Tanzania (PDPC) pale inapohusika.",
      ],
    ),
    (
      "12. Ufutaji wa akaunti na taarifa binafsi",
      [
        "Ndani ya programu: fungua Mafundisho, ingia kwenye akaunti yako, nenda kwenye wasifu na uchague Futa akaunti. Thibitisha nenosiri lako na ombi la ufutaji.",
        "Bila programu: tuma barua pepe kwa support@jifunzebiblia.com kutoka kwenye anuani iliyohusishwa na akaunti yako, ukiweka kichwa “Ombi la Kufuta Akaunti — Jifunze Biblia”. Omba kufutwa kwa akaunti na taarifa zake. Usitume nenosiri au msimbo wa uthibitishaji. Tutathibitisha ombi na kukujulisha baada ya kulishughulikia.",
        "Ufutaji huondoa akaunti na taarifa zake zinazohusishwa katika hifadhidata inayotumika, ikiwemo jina, barua pepe, nenosiri lililohifadhiwa kwa hashing, vipindi vya kuingia, tokeni za uthibitishaji, alama za kupenda, video zilizohifadhiwa na maoni au majibu yanayohusiana na akaunti. Uhifadhi wowote unaohitajika kwa sababu halali umeelezwa katika sehemu ya 10. Kumbukumbu zilizoko kwenye kifaa, kama mistari ya Biblia na sauti zilizopakuliwa, zinaweza kuhitaji kufutwa kwenye mipangilio ya kifaa au kwa kuondoa programu.",
      ],
    ),
    (
      "13. Faragha ya watoto",
      [
        "Watu wa rika mbalimbali wanaweza kusoma na kusikiliza Biblia, kusikiliza Tenzi za Rohoni na kutazama Mafundisho bila akaunti. Usajili wa akaunti na uchapishaji wa maoni unaruhusiwa tu kwa watu wenye umri wa miaka 18 au zaidi. Tunahitaji uthibitisho wa sifa hiyo wakati wa usajili, bila kuomba tarehe kamili ya kuzaliwa.",
        "Hatukusudii kupokea taarifa za usajili kutoka kwa watoto. Ikiwa tutabaini kuwa mtoto amefungua akaunti, tutashughulikia ufutaji wa akaunti na taarifa zake kwa mujibu wa sheria. Wazazi au walezi wanaweza kutujulisha kupitia barua pepe ya msaada. Matumizi yasiyo ya akaunti bado yanaweza kuhusisha taarifa za kiufundi zinazohitajika kutoa maudhui na arifa, kama ilivyoelezwa hapo juu.",
      ],
    ),
    (
      "14. Mabadiliko ya sera",
      [
        "Sera hii inaweza kusasishwa kutokana na mabadiliko ya huduma, teknolojia au sheria zinazotumika. Toleo lililosasishwa na tarehe yake litawekwa kwenye ukurasa rasmi wa sera. Pale inapohitajika, tutawajulisha watumiaji kuhusu mabadiliko muhimu na kuomba ridhaa upya.",
      ],
    ),
    (
      "15. Mawasiliano",
      [
        "Kwa maswali, malalamiko, maombi ya haki za faragha, au maombi ya ufutaji wa akaunti, wasiliana na Michael Nyahende, msanidi wa Jifunze Biblia, kupitia support@jifunzebiblia.com.",
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _brown,
        surfaceTintColor: Colors.transparent,
        title: const Text('Sera ya Faragha'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 35),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _lightGold,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                children: [
                  Icon(Icons.privacy_tip_outlined, color: _gold, size: 48),
                  SizedBox(height: 12),
                  Text(
                    'Sera ya Faragha ya Jifunze Biblia',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _brown,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Toleo la sera: Account Privacy v1',
                    style: TextStyle(color: _secondary),
                  ),
                ],
              ),
            ),
            for (final section in _sections)
              Container(
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _brown.withValues(alpha: 0.09)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.$1,
                      style: const TextStyle(
                        color: _brown,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    for (final paragraph in section.$2) ...[
                      const SizedBox(height: 12),
                      SelectableText(
                        paragraph,
                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 15,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
