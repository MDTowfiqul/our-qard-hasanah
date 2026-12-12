/// Bundled default text for "Our Principles" (আমাদের মূলনীতি),
/// Round 3. The 8 sections are the group's own structure (from
/// their Notion system); the bodies are written in full here,
/// grounded in the Qur'an and Sunnah with references cited inline.
///
/// Educational wording, not a fatwa: Qur'anic text is primary;
/// hadith are named with their sources, and where a narration's
/// chain is discussed by scholars the wording says so and rests on
/// the agreed principle instead.
///
/// A workspace admin may override this text per workspace (stored
/// on the workspace document); when no override exists this default
/// is shown. Both languages are always carried together.
class PrincipleSection {
  const PrincipleSection({
    required this.titleEn,
    required this.titleBn,
    required this.bodyEn,
    required this.bodyBn,
  });

  final String titleEn;
  final String titleBn;
  final String bodyEn;
  final String bodyBn;

  Map<String, dynamic> toJson() => {
    'titleEn': titleEn,
    'titleBn': titleBn,
    'bodyEn': bodyEn,
    'bodyBn': bodyBn,
  };

  factory PrincipleSection.fromJson(Map<String, dynamic> j) =>
      PrincipleSection(
        titleEn: j['titleEn'] as String? ?? '',
        titleBn: j['titleBn'] as String? ?? '',
        bodyEn: j['bodyEn'] as String? ?? '',
        bodyBn: j['bodyBn'] as String? ?? '',
      );

  PrincipleSection copyWith({
    String? titleEn,
    String? titleBn,
    String? bodyEn,
    String? bodyBn,
  }) => PrincipleSection(
    titleEn: titleEn ?? this.titleEn,
    titleBn: titleBn ?? this.titleBn,
    bodyEn: bodyEn ?? this.bodyEn,
    bodyBn: bodyBn ?? this.bodyBn,
  );
}

/// The 8 default sections, in order.
const List<PrincipleSection> defaultPrinciples = [
  PrincipleSection(
    titleEn: '1. Our Purpose',
    titleBn: '১. আমাদের উদ্দেশ্য',
    bodyEn:
        'We give Qard Hasanah — interest-free loans — to help our members in genuine need, seeking only the pleasure of Allah. The borrower repays exactly what was borrowed: no interest, no fee, no extra of any kind.\n\n'
        'Allah praises this lending: "Who is it that would loan Allah a goodly loan, so He may multiply it for him many times over?" (Qur\'an 2:245; see also 57:11 and 64:17). A loan given for Allah\'s sake is a door to reward, and a shield for our brothers and sisters against interest-based debt, which Allah has forbidden (2:275–279).\n\n'
        'Our aim is help with dignity: the one in need is supported quietly, without humiliation, and the one who lends expects reward from Allah alone.',
    bodyBn:
        'আমরা কর্যে হাসানা দিই — সুদমুক্ত ঋণ — প্রকৃত প্রয়োজনে আমাদের সদস্যদের সাহায্য করার জন্য, একমাত্র আল্লাহর সন্তুষ্টির উদ্দেশ্যে। ঋণগ্রহীতা ঠিক যতটুকু নিয়েছেন ততটুকুই পরিশোধ করেন: কোনো সুদ নয়, কোনো ফি নয়, কোনো অতিরিক্ত নয়।\n\n'
        'আল্লাহ এই ঋণদানের প্রশংসা করেছেন: "কে আছে, যে আল্লাহকে উত্তম ঋণ দেবে? তাহলে তিনি তা তার জন্য বহুগুণ বাড়িয়ে দেবেন" (কুরআন ২:২৪৫; আরও দেখুন ৫৭:১১ ও ৬৪:১৭)। আল্লাহর জন্য দেওয়া ঋণ সওয়াবের দরজা, এবং সুদভিত্তিক ঋণের বিরুদ্ধে আমাদের ভাই-বোনদের জন্য ঢাল — যা আল্লাহ হারাম করেছেন (২:২৭৫–২৭৯)।\n\n'
        'আমাদের লক্ষ্য মর্যাদা রক্ষা করে সাহায্য করা: অভাবীকে নীরবে সহায়তা করা হবে, অপমান ছাড়া; আর ঋণদাতা প্রতিদান আশা করবেন একমাত্র আল্লাহর কাছ থেকে।',
  ),
  PrincipleSection(
    titleEn: '2. Core Principles',
    titleBn: '২. মূলনীতিসমূহ',
    bodyEn:
        '• No riba (interest) in any form. "Allah has permitted trade and has forbidden riba" (2:275); believers are commanded to give up what remains of riba (2:278) and warned against consuming it multiplied (3:130).\n\n'
        '• No stipulated benefit. Scholars agree that any benefit made a condition of a loan — extra money, a gift, a service — turns it into riba. A narration states, "Every loan that draws a benefit is riba" (reported in the Musnad of al-Harith ibn Abi Usamah; its chain is discussed by scholars, but the principle itself is agreed). So we never make a benefit a condition, and we never expect one.\n\n'
        '• The debt is written down. Allah commands that debts for a fixed term be written, with a just scribe and witnesses (2:282). Our records in this app serve that command.\n\n'
        '• Ease for the one in hardship. "If someone is in hardship, then let there be postponement until a time of ease; and if you give it as charity, that is better for you" (2:280).\n\n'
        '• Repayment is a trust. The Prophet ﷺ said, "The best of you are the best in repayment" (Sahih al-Bukhari 2393). Delaying payment while able to pay is injustice (Sahih al-Bukhari 2400; Sahih Muslim 1564).',
    bodyBn:
        '• কোনো রূপেই সুদ নয়। "আল্লাহ ব্যবসাকে হালাল করেছেন এবং সুদকে হারাম করেছেন" (২:২৭৫); মুমিনদের সুদের অবশিষ্টাংশ ছেড়ে দিতে বলা হয়েছে (২:২৭৮) এবং বহুগুণ সুদ খেতে নিষেধ করা হয়েছে (৩:১৩০)।\n\n'
        '• শর্তযুক্ত কোনো সুবিধা নয়। আলেমগণ একমত যে ঋণের শর্ত হিসেবে কোনো সুবিধা — অতিরিক্ত টাকা, উপহার বা সেবা — নির্ধারণ করলেই তা সুদ হয়ে যায়। একটি বর্ণনায় এসেছে, "যে ঋণ কোনো সুবিধা টেনে আনে, তা-ই সুদ" (মুসনাদে হারিস ইবনে আবি উসামা; এর সনদ নিয়ে আলেমদের আলোচনা আছে, তবে মূলনীতিটি সর্বসম্মত)। তাই আমরা কখনো সুবিধাকে শর্ত করি না, আশাও করি না।\n\n'
        '• ঋণ লিখে রাখতে হবে। নির্দিষ্ট মেয়াদের ঋণ লিখে রাখা, ন্যায়পরায়ণ লেখক ও সাক্ষীর নির্দেশ আল্লাহ দিয়েছেন (২:২৮২)। এই অ্যাপের হিসাব সেই নির্দেশ পালনের মাধ্যম।\n\n'
        '• অভাবীর জন্য সহজতা। "যদি কেউ অভাবগ্রস্ত হয়, তবে স্বচ্ছলতা পর্যন্ত অবকাশ দাও; আর যদি সদকা করে দাও, তা তোমাদের জন্য উত্তম" (২:২৮০)।\n\n'
        '• পরিশোধ একটি আমানত। নবী ﷺ বলেছেন, "তোমাদের মধ্যে সর্বোত্তম সে-ই, যে পরিশোধে সর্বোত্তম" (সহীহ বুখারী ২৩৯৩)। সামর্থ্য থাকা সত্ত্বেও পরিশোধে দেরি করা জুলুম (সহীহ বুখারী ২৪০০; সহীহ মুসলিম ১৫৬৪)।',
  ),
  PrincipleSection(
    titleEn: '3. Lending Policy',
    titleBn: '৩. ঋণদান নীতি',
    bodyEn:
        'Before a loan is given, the borrower\'s need and purpose are verified with the members. The amount should match the real need — no more than necessary.\n\n'
        'While one loan is running, the borrower does not take a new loan from another member. A second loan is considered only after the first is settled, or by clear agreement of the members in a genuine emergency.\n\n'
        'Every loan has: the amount, the date taken, the promised repayment date, and a witness who knows of it. These are recorded before or at the time the money changes hands, following the command to write debts down (2:282).\n\n'
        'No interest, fee, gift, or favour may be attached to the loan — before, during, or as a condition of it. If a borrower later wishes to give something voluntarily out of gratitude, without it ever being asked, expected, or customary, that is his own choice; our policy is that nothing is expected.\n\n'
        'Loan size follows trust and record: a member who has missed a deadline (yellow card) does not receive a large loan; a member with a red card receives no loan until the members decide otherwise.',
    bodyBn:
        'ঋণ দেওয়ার আগে সদস্যদের সাথে ঋণগ্রহীতার প্রয়োজন ও উদ্দেশ্য যাচাই করা হবে। পরিমাণ প্রকৃত প্রয়োজনের সমান হবে — প্রয়োজনের বেশি নয়।\n\n'
        'একটি ঋণ চলমান থাকতে ঋণগ্রহীতা অন্য সদস্যের কাছ থেকে নতুন ঋণ নেবেন না। প্রথমটি শেষ হওয়ার পর, অথবা প্রকৃত জরুরি প্রয়োজনে সদস্যদের স্পষ্ট সম্মতিতে, দ্বিতীয় ঋণ বিবেচনা করা হবে।\n\n'
        'প্রতিটি ঋণের থাকবে: পরিমাণ, গ্রহণের তারিখ, পরিশোধের ওয়াদা তারিখ এবং অবগত একজন সাক্ষী। টাকা হস্তান্তরের আগে বা সময়েই এগুলো লিখে রাখা হবে — ঋণ লিখে রাখার নির্দেশ অনুযায়ী (২:২৮২)।\n\n'
        'ঋণের সাথে কোনো সুদ, ফি, উপহার বা অনুগ্রহ জুড়ে দেওয়া যাবে না — আগে, মাঝে বা শর্ত হিসেবে। পরে ঋণগ্রহীতা কৃতজ্ঞতাবশত স্বেচ্ছায় কিছু দিতে চাইলে, যা কখনো চাওয়া, আশা করা বা প্রচলিত নয়, তা তার নিজের সিদ্ধান্ত; আমাদের নীতি হলো কিছুই আশা করা হবে না।\n\n'
        'ঋণের পরিমাণ আস্থা ও রেকর্ড অনুযায়ী হবে: মেয়াদ পেরিয়েছেন এমন সদস্য (হলুদ কার্ড) বড় ঋণ পাবেন না; লাল কার্ডধারী সদস্য সদস্যদের সিদ্ধান্ত ছাড়া ঋণ পাবেন না।',
  ),
  PrincipleSection(
    titleEn: '4. Management Policy',
    titleBn: '৪. পরিচালনা নীতি',
    bodyEn:
        'The group is run by consultation (shura): "…whose affair is consultation among themselves" (42:38); the Prophet ﷺ was commanded to consult his companions (3:159). Decisions about membership, loan limits, and exceptions are taken together, not by one person alone.\n\n'
        'The admin keeps the records, guards the borrowers\' private information, and applies these principles equally to everyone, including himself. Admin rights exist to protect the group\'s trust, not for personal benefit; no one may take any benefit from the group\'s funds or records.\n\n'
        'Discipline is by the card rule we agreed: missing a repayment deadline gives one yellow card; two yellow cards make one red card. A yellow card stops large loans; a red card stops all loans. Cards are a reminder system, not a punishment — their purpose is to protect the fund and the borrower\'s own record.\n\n'
        'Disagreements are settled by returning to the Qur\'an and Sunnah and to these written principles, with the members\' consultation. Whoever breaks the principles is dealt with by the members\' collective decision.',
    bodyBn:
        'দল পরিচালিত হবে পরামর্শের (শূরা) মাধ্যমে: "…তাদের কাজ পরস্পর পরামর্শের ভিত্তিতে হয়" (৪২:৩৮); নবী ﷺ-কে সাহাবীদের সাথে পরামর্শের নির্দেশ দেওয়া হয়েছিল (৩:১৫৯)। সদস্যপদ, ঋণের সীমা ও ব্যতিক্রমের সিদ্ধান্ত একসাথে নেওয়া হবে, একা কারো সিদ্ধান্তে নয়।\n\n'
        'অ্যাডমিন হিসাব সংরক্ষণ করেন, ঋণগ্রহীতাদের ব্যক্তিগত তথ্য রক্ষা করেন এবং নিজেরসহ সবার ক্ষেত্রে এই নীতিমালা সমানভাবে প্রয়োগ করেন। অ্যাডমিনের ক্ষমতা দলের আমানত রক্ষার জন্য, ব্যক্তিগত সুবিধার জন্য নয়; দলের তহবিল বা হিসাব থেকে কেউ কোনো সুবিধা নিতে পারবেন না।\n\n'
        'শৃঙ্খলা আমাদের সম্মত কার্ড-নিয়মে চলবে: পরিশোধের মেয়াদ পেরোলে একটি হলুদ কার্ড; দুটি হলুদ কার্ডে একটি লাল কার্ড। হলুদ কার্ডে বড় ঋণ বন্ধ; লাল কার্ডে সব ঋণ বন্ধ। কার্ড শাস্তি নয়, স্মরণ করানোর ব্যবস্থা — উদ্দেশ্য তহবিল ও ঋণগ্রহীতার নিজের রেকর্ড রক্ষা করা।\n\n'
        'মতবিরোধ মীমাংসা হবে কুরআন-সুন্নাহ ও এই লিখিত নীতিমালার দিকে ফিরে, সদস্যদের পরামর্শে। নীতিমালা লঙ্ঘনকারীর বিষয়ে সদস্যদের সম্মিলিত সিদ্ধান্তে ব্যবস্থা নেওয়া হবে।',
  ),
  PrincipleSection(
    titleEn: '5. Lender Policy',
    titleBn: '৫. ঋণ প্রদানকারী/দাতা নীতি',
    bodyEn:
        'Lend only what you can afford to wait for. A Qard Hasanah is given expecting reward from Allah; the lender should not lend money whose delay would harm his own family\'s needs.\n\n'
        'The lender sets no condition beyond repayment of the same amount by the agreed date. He does not ask for, hint at, or accept a stipulated benefit, and he avoids accepting gifts from the borrower while the loan is outstanding if they could be tied to the loan.\n\n'
        'When the date comes: if the borrower is in hardship, the lender gives respite until ease, as Allah commands (2:280). The Prophet ﷺ told of a man who used to give respite to his debtors and overlook the hard-pressed, and Allah forgave him (Sahih Muslim 3006). Reminding is done gently and privately — never by public shaming, for charity followed by injury loses its worth (2:262–264).\n\n'
        'The lender keeps his own record of what he gave and informs the admin, so the group\'s record stays complete and truthful.',
    bodyBn:
        'শুধু ততটুকুই ঋণ দিন, যতটুকুর জন্য অপেক্ষা করা আপনার পক্ষে সম্ভব। কর্যে হাসানা দেওয়া হয় আল্লাহর কাছ থেকে সওয়াবের আশায়; যে টাকার দেরিতে নিজের পরিবারের প্রয়োজন ক্ষতিগ্রস্ত হবে, তা ঋণ দেওয়া উচিত নয়।\n\n'
        'ওয়াদা তারিখে একই পরিমাণ ফেরত পাওয়া ছাড়া ঋণদাতা আর কোনো শর্ত দেবেন না। তিনি শর্তযুক্ত সুবিধা চাইবেন না, ইঙ্গিতও করবেন না, গ্রহণও করবেন না; ঋণ চলমান থাকতে ঋণগ্রহীতার উপহার গ্রহণেও সতর্ক থাকবেন, যদি তা ঋণের সাথে জড়িত হতে পারে।\n\n'
        'তারিখ এলে: ঋণগ্রহীতা অভাবগ্রস্ত হলে ঋণদাতা স্বচ্ছলতা পর্যন্ত অবকাশ দেবেন, যেমন আল্লাহ নির্দেশ দিয়েছেন (২:২৮০)। নবী ﷺ এমন এক ব্যক্তির কথা বলেছেন, যিনি ঋণগ্রহীতাদের অবকাশ দিতেন ও অভাবীকে ছাড় দিতেন — আল্লাহ তাঁকে ক্ষমা করেছেন (সহীহ মুসলিম ৩০০৬)। স্মরণ করানো হবে নরমভাবে ও গোপনে — প্রকাশ্যে লজ্জা দিয়ে নয়; কষ্ট দিয়ে অনুসরণ করা দানের মূল্য নষ্ট হয়ে যায় (২:২৬২–২৬৪)।\n\n'
        'ঋণদাতা নিজের দেওয়ার হিসাব রাখবেন এবং অ্যাডমিনকে জানাবেন, যাতে দলের হিসাব পূর্ণ ও সত্য থাকে।',
  ),
  PrincipleSection(
    titleEn: '6. Borrower Policy',
    titleBn: '৬. ঋণ গ্রহণকারী নীতি',
    bodyEn:
        'Borrow only for a genuine need, and only the amount the need requires. Before borrowing, discuss it with the members honestly — the purpose, the amount, and how repayment will happen.\n\n'
        'Repay by the promised date. Keeping a promise is part of faith, and the Prophet ﷺ praised those best in repayment (Sahih al-Bukhari 2393). A borrower who can pay but delays commits injustice (Sahih al-Bukhari 2400; Sahih Muslim 1564) and earns a yellow card under our rule.\n\n'
        'If repayment on time becomes impossible, inform the members before the date passes — do not stay silent. Genuine hardship will be met with respite (2:280); silence and avoidance break trust.\n\n'
        'While a loan is running, do not borrow from another member. Do not use the loan for extravagance or for anything haram. The money is a trust (amanah) until it is returned.',
    bodyBn:
        'শুধু প্রকৃত প্রয়োজনে ঋণ নিন, এবং প্রয়োজনের পরিমাণেই নিন। ঋণ নেওয়ার আগে সদস্যদের সাথে সততার সাথে আলোচনা করুন — উদ্দেশ্য, পরিমাণ এবং কীভাবে পরিশোধ হবে।\n\n'
        'ওয়াদা তারিখের মধ্যে পরিশোধ করুন। ওয়াদা রক্ষা ঈমানের অংশ, এবং নবী ﷺ পরিশোধে সর্বোত্তমদের প্রশংসা করেছেন (সহীহ বুখারী ২৩৯৩)। সামর্থ্য থাকা সত্ত্বেও দেরি করা জুলুম (সহীহ বুখারী ২৪০০; সহীহ মুসলিম ১৫৬৪) এবং আমাদের নিয়মে এতে হলুদ কার্ড হয়।\n\n'
        'সময়মতো পরিশোধ অসম্ভব হয়ে গেলে তারিখ পেরোনোর আগেই সদস্যদের জানান — চুপ থাকবেন না। প্রকৃত অভাবের ক্ষেত্রে অবকাশ দেওয়া হবে (২:২৮০); নীরবতা ও এড়িয়ে চলা আস্থা ভাঙে।\n\n'
        'একটি ঋণ চলমান থাকতে অন্য সদস্যের কাছ থেকে ঋণ নেবেন না। ঋণের টাকা অপচয় বা হারাম কাজে ব্যবহার করবেন না। ফেরত দেওয়ার আগ পর্যন্ত এই টাকা একটি আমানত।',
  ),
  PrincipleSection(
    titleEn: '7. Witness Policy',
    titleBn: '৭. সাক্ষী নীতি',
    bodyEn:
        'Every loan has a witness who is present or fully informed: who borrowed, how much, and by when it will be repaid. Allah commands witnesses for debts (2:282) and that witnesses not refuse when called.\n\n'
        'The witness should be just and trustworthy, able to recall the agreement truthfully if a disagreement arises. The witness\'s name and mobile number are recorded with the loan.\n\n'
        'The witness does not guarantee the loan unless he separately and clearly agrees to do so; his role is to testify to the truth of the agreement. If a dispute occurs, the witness speaks the truth even if it is against his own friend, for Allah commands standing firm for justice (4:135).',
    bodyBn:
        'প্রতিটি ঋণের একজন সাক্ষী থাকবেন, যিনি উপস্থিত থাকবেন বা পূর্ণভাবে অবগত থাকবেন: কে ঋণ নিলেন, কত টাকা, এবং কবে পরিশোধ করবেন। আল্লাহ ঋণের ক্ষেত্রে সাক্ষীর নির্দেশ দিয়েছেন (২:২৮২) এবং সাক্ষীকে ডাকা হলে অস্বীকার করতে নিষেধ করেছেন।\n\n'
        'সাক্ষী হবেন ন্যায়পরায়ণ ও বিশ্বস্ত, যাতে মতবিরোধ হলে চুক্তির সত্যতা স্মরণ করে বলতে পারেন। সাক্ষীর নাম ও মোবাইল নম্বর ঋণের সাথে লিখে রাখা হবে।\n\n'
        'সাক্ষী ঋণের জামিন হবেন না, যদি না তিনি আলাদাভাবে স্পষ্টভাবে তাতে রাজি হন; তাঁর ভূমিকা চুক্তির সত্যতার সাক্ষ্য দেওয়া। বিরোধ হলে সাক্ষী সত্য বলবেন, তা নিজের বন্ধুর বিরুদ্ধে গেলেও — কারণ আল্লাহ ন্যায়ের পক্ষে দৃঢ়ভাবে দাঁড়াতে নির্দেশ দিয়েছেন (৪:১৩৫)।',
  ),
  PrincipleSection(
    titleEn: '8. Record-Keeping Policy',
    titleBn: '৮. হিসাব রক্ষণ ও সংরক্ষণ নীতি',
    bodyEn:
        'Every loan is written down at the time it is made — small or large. Allah says writing debts "is more just in the sight of Allah, stronger as evidence, and more likely to prevent doubt" (2:282). Our record for each loan: borrower, amount, date taken, promised date, witness, and the actual repayment date when paid.\n\n'
        'Records are kept truthful and up to date: repayments are entered the day they happen, and a stored total is never quietly changed — if a total and the loan list disagree, the mismatch is flagged and checked openly, not hidden.\n\n'
        'Borrowers\' private information — phone, address, witness details — is guarded: only the admin can see it, and it is never shared outside the group. The borrower\'s dignity is part of the trust.\n\n'
        'Backups are kept so the record survives a lost phone: the admin takes an online backup after important changes, and the group can restore an earlier state if something goes wrong. The record belongs to the group, not to one device.',
    bodyBn:
        'প্রতিটি ঋণ দেওয়ার সময়েই লিখে রাখা হবে — ছোট হোক বা বড়। আল্লাহ বলেছেন, ঋণ লিখে রাখা "আল্লাহর কাছে অধিক ন্যায়সংগত, সাক্ষ্যের জন্য অধিক দৃঢ় এবং সন্দেহ দূর করার জন্য অধিক উপযোগী" (২:২৮২)। প্রতিটি ঋণের হিসাব: ঋণগ্রহীতা, পরিমাণ, গ্রহণের তারিখ, ওয়াদা তারিখ, সাক্ষী এবং পরিশোধ হলে প্রকৃত পরিশোধের তারিখ।\n\n'
        'হিসাব সত্য ও হালনাগাদ রাখা হবে: পরিশোধ যেদিন হবে সেদিনই লেখা হবে, এবং সংরক্ষিত মোট কখনো নীরবে বদলানো হবে না — মোট ও ঋণের তালিকায় অমিল থাকলে তা চিহ্নিত করে খোলাখুলি যাচাই করা হবে, লুকানো হবে না।\n\n'
        'ঋণগ্রহীতাদের ব্যক্তিগত তথ্য — মোবাইল, ঠিকানা, সাক্ষীর বিবরণ — সুরক্ষিত থাকবে: শুধু অ্যাডমিন তা দেখতে পাবেন, এবং দলের বাইরে তা কখনো শেয়ার করা হবে না। ঋণগ্রহীতার মর্যাদাও আমানতের অংশ।\n\n'
        'ফোন হারালেও হিসাব টিকে থাকতে ব্যাকআপ রাখা হবে: গুরুত্বপূর্ণ পরিবর্তনের পর অ্যাডমিন অনলাইন ব্যাকআপ নেবেন, এবং কিছু ভুল হলে দল আগের অবস্থায় ফিরতে পারবে। হিসাবটি দলের, কোনো একক ডিভাইসের নয়।',
  ),
];
