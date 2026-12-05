// MARK: - Build Plan
//
// VibeTipper — a single-screen tip calculator driven by emoji vibes.
//
// Architecture:
//   1. VibeOption model: emoji + captions array + tip percentage
//   2. ContentView with @State for all UI state (no separate view model needed)
//   3. Sections: header, bill input, emoji grid, results card, controls, share
//   4. Cents-based bill input: raw digit string → Int cents → Double dollars
//   5. Locale-aware currency formatting via Foundation .currency format style
//   6. Random caption per vibe picked once on app launch
//   7. Share button with random label, native share sheet
//   8. Native review prompt after 100th tip calculation via StoreKit
//
// Layout:
//   ScrollView → VStack with card-style sections on a grouped background
//   Emoji grid: 3×2 LazyVGrid with large tappable buttons + bounce animation
//   Results + controls animate in only when bill > 0 and a vibe is selected

import SwiftUI
import StoreKit

// MARK: - Model

/// A single emoji-based tip option with multiple possible captions and a tip percentage.
struct VibeOption: Identifiable, Equatable {
    var id: String { emoji }
    let emoji: String
    let captions: [String] // Pool of captions — one is picked randomly per session
    let percentage: Double  // Decimal form: 0.15 = 15%
}

/// All vibe options in display order — fills a 3×2 grid, lowest to highest.
/// Each option has caption alternatives that rotate randomly on each app launch.
private let vibeOptions: [VibeOption] = [
    // Row 1: 5%, 15%, 18%
    .init(emoji: "\u{1F480}", captions: [
        "You woke up and chose violence.",
        "This is a declaration of war.",
        "Tell me you're never coming back without telling me.",
        "Scorched earth. Respect.",
        "You're not tipping. You're leaving a receipt for an insult.",
        "This isn't a tip. It's a goodbye letter.",
        "Bridges don't just burn themselves.",
        "The server will remember this. Forever.",
        "Bold. Unhinged. Historic.",
        "You chose chaos and chaos chose you back.",
        "Somewhere a server just felt a chill.",
        "This tip says 'lose my number.'",
        "That's not a tip. That's a dare.",
        "You're not mad. You're just done.",
        "This is the tip equivalent of leaving a one-star review.",
        "Congratulations, you've chosen to be someone's villain origin story.",
        "That's... technically still a tip.",
        "Legal but devastating.",
        "The audacity is immaculate.",
        "This tip has the same energy as unfolding a napkin and leaving.",
        "Five percent. On purpose. In public.",
        "You didn't pick this by accident and we both know it.",
        "This is between you and God now.",
        "This is the nuclear option and you pressed the button.",
        "This is the emoji equivalent of slow clapping on your way out.",
        "Service was so bad you chose to make a statement.",
        "Five percent says 'I wanted you to know I thought about it.'",
        "You left just enough to prove it was intentional.",
        "A moment of silence for this server's faith in humanity.",
        "The skull was right there and you picked it. On purpose.",
        "Therapy might have been cheaper than this level of petty.",
        "This is what happens when the bread takes 40 minutes.",
        "Your server's villain arc starts now.",
        "That tip said everything your Yelp review couldn't.",
        "You didn't come here to make friends.",
        "Five percent. Cold. Calculated. Iconic.",
        "This tip belongs in a true crime podcast.",
        "Somewhere, a restaurant manager just got a bad feeling.",
        "You left a tip that requires an explanation you'll never give.",
        "That's the kind of tip that gets discussed in the back.",
        "Not all heroes wear capes. Some leave five percent.",
        "You chose the skull. The skull chose consequences.",
        "You tipped like a supervillain and honestly, iconic.",
        "This tip is a crime scene and you're the evidence.",
        "That's not a tip. That's a restraining order.",
        "You chose violence and violence said thank you.",
        "Emotionally devastating. Mathematically legal.",
    ], percentage: 0.05),
    .init(emoji: "\u{1F610}", captions: [
        "It happened. Correctly.",
        "Perfectly adequate.",
        "Nothing caught fire.",
        "Standards were met.",
        "We were fed. Technically.",
        "No complaints. No compliments.",
        "It was fine. That's the whole review.",
        "Aggressively mid.",
        "The bare minimum was achieved.",
        "Nobody cried. Success.",
        "Participation trophy earned.",
        "Fifteen percent says 'I noticed you exist.'",
        "A generous interpretation of fine.",
        "Not bad is the best I can do here.",
        "They showed up. I showed up. We're even.",
        "Adequate. And I mean that literally.",
        "The food arrived. At a table. Where I was sitting.",
        "I am acknowledging this experience with money.",
        "Underwhelming but lawful.",
        "A perfectly beige experience.",
        "The tip equivalent of a firm handshake.",
        "I have no strong feelings and this tip proves it.",
        "This meal will not appear in my memoirs.",
        "Tipping out of obligation and we both know it.",
        "The vibes were... present.",
        "A solid C+. Moving on.",
        "Everything was fine and nothing was great.",
        "I won't be writing a Yelp review about this.",
        "Fifteen percent. The universal 'it was okay.'",
        "Edible. Serviceable. Forgettable.",
        "This experience was a straight line.",
        "I experienced dining.",
        "Technically, everything went right.",
        "No highs. No lows. Just... lunch.",
        "I will remember nothing about this in 48 hours.",
        "Fine. Just fine. Extremely fine.",
        "This is the 'seen' of tips.",
        "The tip you leave when you have nothing to say.",
        "Neither impressed nor offended. Rare talent.",
        "My expectations were met. They were low, but met.",
        "Functional. Like a Honda Civic.",
        "This meal existed and now it's over.",
        "I have no notes. I also have no praise.",
        "If elevator music were a dining experience.",
        "Already forgot what I ordered and I'm still here.",
        "Fifteen percent. The polite way to say 'meh' with money.",
        "This tip is a participation trophy and I'm okay with that.",
    ], percentage: 0.15),
    .init(emoji: "\u{1F642}", captions: [
        "Honestly? Pretty solid.",
        "No drama. Just nice.",
        "Better than expected, actually.",
        "Quietly impressive.",
        "Pleasantly surprised. Don't let it go to your head.",
        "Good vibes. Earned it.",
        "Eighteen percent says 'I noticed the effort.'",
        "A warm 'thank you' in tip form.",
        "Above average and they should know it.",
        "They cared. I could tell. Rare these days.",
        "Someone was actually trying and it showed.",
        "Solid. Genuinely solid. I don't say that often.",
        "Not flashy. Just good. The sleeper hit of meals.",
        "Everything worked and I'm almost suspicious.",
        "Reliable. Comfortable. Underrated combo.",
        "Eighteen percent because fifteen felt disrespectful.",
        "A real 'no notes' situation. And I always have notes.",
        "Good enough that I noticed it was good. That never happens.",
        "Smooth. Clean. Appreciated. The holy trinity.",
        "The quiet confidence of a well-run meal.",
        "Genuinely pleasant. Not a word I use lightly.",
        "I'm tipping with mild enthusiasm and that's my highest gear.",
        "Competence is underrated. This was aggressively competent.",
        "They earned the extra three percent and they know it.",
        "Good service. No asterisks. No fine print.",
        "This felt easy. Which means they worked hard.",
        "Low-key excellent.",
        "Eighteen percent. The 'I see you' tip.",
        "Not trying to be a hero. Just quietly nailing it.",
        "Effortlessly decent. An endangered species.",
        "This is the tip for servers who actually refill your water.",
        "Service was a quiet 8 out of 10.",
        "I didn't have to ask for anything twice.",
        "Eighteen. Because fifteen felt stingy and twenty felt generous.",
        "You know when everything just flows? That. Exactly that.",
        "They made it easy and honestly that's all I ever wanted.",
        "No complaints. And I actually mean it this time.",
        "The kind of service that makes you think 'huh, nice.'",
        "My faith in dining out has been mildly restored.",
        "Surprisingly pleasant. Emphasis on surprisingly.",
        "They refilled my water without me doing the eye thing.",
        "Eighteen percent. The 'okay I respect that' tip.",
        "This meal quietly overdelivered.",
        "Good service is invisible. I saw nothing. Well done.",
        "Didn't have to flag anyone down once. Miracle.",
        "Better than fine. I don't have a word for it. Just better.",
        "Low maintenance meal. High satisfaction.",
    ], percentage: 0.18),
    // Row 2: 20%, 25%, 30%
    .init(emoji: "\u{1F604}", captions: [
        "That was a great time. Don't act surprised.",
        "I'd come back tomorrow. And I don't say that.",
        "Everyone at this table is happy. That never happens.",
        "Twenty percent. No hesitation. No regrets.",
        "That hit different and I'm not being dramatic.",
        "I'm leaving satisfied and slightly emotional about it.",
        "Suspiciously solid. Like too good. What's the catch.",
        "Twenty percent. The tip of someone having a great night.",
        "I'd recommend this place to strangers unprompted.",
        "Worth every penny. And I'm cheap.",
        "The kind of meal you text someone about. Mid-bite.",
        "Everything just clicked. Don't question it.",
        "I'm full, I'm happy, and I'm not mad about the prices.",
        "Twenty percent. The gold standard. Earned tonight.",
        "I'd bring my pickiest friend here and not sweat it.",
        "This is the 'yeah we're coming back' tip.",
        "Great food. Great service. I have nothing sarcastic to say.",
        "I didn't have to think about it. Twenty. Done.",
        "Felt taken care of. Is this what rich people feel like?",
        "This meal was a genuine pleasure and I'm not being polite.",
        "The kind of night you wish you could bottle.",
        "Twenty percent because they made it look easy. It's not.",
        "I'd leave a five-star review and not feel like a liar.",
        "The tip you leave when you're genuinely smiling at the check.",
        "Repeat customer status: unlocked.",
        "Everything I wanted and nothing I didn't. Sorcery.",
        "Twenty percent. Happily. Willingly. Without math.",
        "The whole experience flowed like someone rehearsed it.",
        "I'd bookmark this place if restaurants had URLs.",
        "No notes. Would dine again. Immediately.",
        "The server read the room like they wrote it.",
        "Adding this to the rotation. Inner circle.",
        "Twenty percent. Because I'm not a monster.",
        "This meal just fixed something in me.",
        "I'll be back. Same server. By name.",
        "The experience exceeded the price. Almost never true.",
        "This is the 'tell your friends' tier.",
        "A genuinely good time. No asterisks.",
        "Twenty percent. Gladly. Joyfully.",
        "Everything was right. I'm suspicious but grateful.",
        "This dinner just became a core memory.",
        "Twenty percent because honestly they deserve more.",
        "I came here hungry and I'm leaving happy. That's all I ever ask.",
        "This restaurant just made the group chat.",
        "I'm tipping twenty because tipping fifteen would haunt me.",
        "That was so good I forgot to take a picture of my food.",
        "The kind of meal that makes you forgive the parking situation.",
    ], percentage: 0.20),
    .init(emoji: "\u{1F929}", captions: [
        "They got the assignment.",
        "Okay that was impressive. And I don't impress easy.",
        "Consider me a regular now. I didn't consent to this.",
        "I felt like the only table in the room.",
        "Twenty-five because twenty was an insult to what just happened.",
        "That wasn't service. That was a performance.",
        "Impeccable. And I use that word maybe twice a year.",
        "They didn't just do their job. They made it an art form.",
        "I'm emotionally attached to this restaurant now. It's a problem.",
        "The kind of meal you describe in unnecessary detail later.",
        "This server deserves a raise and I'm doing my part.",
        "Twenty-five percent. They earned every extra point.",
        "I didn't know I could enjoy a meal this much. Concerning.",
        "Above and beyond. Like genuinely. Not the corporate version.",
        "The service had its own personality. And it was charming.",
        "They made me feel like a regular and it's my first time here.",
        "This meal had a plot arc and the ending was perfect.",
        "I'm not just tipping. I'm applauding.",
        "Service so good I forgot to check my phone. That's never happened.",
        "This is the 'I'm telling everyone I know' tip.",
        "They read the room like they wrote it and directed it.",
        "Twenty-five percent. Because this was genuinely special.",
        "The kind of dinner that resets your whole mood.",
        "They made it look effortless. It definitely wasn't.",
        "Everything was dialed in. Everything. I checked.",
        "This wasn't just good. This was memorable. Annoyingly so.",
        "I'd write a thank-you note if that wasn't unhinged.",
        "Attention to detail was almost suspicious.",
        "Twenty-five percent. They set a new standard tonight.",
        "The server anticipated everything. Either psychic or just that good.",
        "I felt genuinely taken care of. Like as a human being.",
        "The meal I'll unfairly compare every future meal to.",
        "This went beyond service into actual hospitality.",
        "Twenty-five percent says 'you changed my expectations.'",
        "Not tipping out of obligation. Tipping out of admiration.",
        "The kind of meal you remember on a random Tuesday.",
        "They turned dinner into something worth savoring. And bragging about.",
        "I came for food and left with an experience. Didn't ask for it.",
        "Service so smooth it felt choreographed.",
        "They made every small thing feel intentional. Mildly terrifying.",
        "This server could run a country. I'm not kidding.",
        "I don't give this tip often. This one was earned.",
        "The kind of night you try to recreate and never quite can.",
        "They treated us like guests, not customers. There's a difference.",
        "This is what happens when someone actually loves their job.",
        "Twenty-five percent. A standing ovation in tip form.",
        "I'm tipping twenty-five and mentally composing a speech about it.",
    ], percentage: 0.25),
    .init(emoji: "\u{1F451}", captions: [
        "This is deeply unnecessary.",
        "I have entered patron mode.",
        "This is for the plot.",
        "We're doing theater now.",
        "Financially irresponsible. Spiritually immaculate.",
        "Your accountant wouldn't approve. Your server does.",
        "You didn't come here to be reasonable.",
        "Thirty percent. Without hesitation. Legend.",
        "This is the tip equivalent of a standing ovation.",
        "You just made someone's shift.",
        "Absurdly generous. Absolutely correct.",
        "This tip has its own entrance music.",
        "They'll talk about this tip in the break room.",
        "Reckless generosity. No regrets.",
        "Your server is about to tell everyone about you.",
        "Thirty percent. Your server just named their firstborn after you.",
        "That's not a tip. That's a legacy.",
        "They're naming a menu item after you.",
        "You're the reason servers fight over sections.",
        "Someone just had their faith in humanity restored.",
        "The crown was always yours.",
        "Excessive? Maybe. Correct? Absolutely.",
        "Your reputation at this restaurant is now legendary.",
        "This tip just changed someone's Tuesday.",
        "That's patron saint behavior.",
        "You could've tipped less. You chose not to. Respect.",
        "You just tipped more than some people's entire meal.",
        "Your wallet is crying but your karma is thriving.",
        "That tip just echoed through the kitchen.",
        "You tipped like someone who doesn't check their bank app after dinner.",
        "You just got mentally upgraded to VIP.",
        "The waiter is now emotionally attached to you.",
        "This tip has more confidence than most people's entire personality.",
        "Dangerously generous. Unapologetically iconic.",
        "Bold. Reckless. Generous. All at once.",
        "That's the kind of tip that gets you remembered by first name.",
        "Somewhere a server just whispered 'I love my job.'",
        "You're not rich. You're just built different.",
        "Thirty percent like it was the bare minimum. Terrifying.",
        "The audacity to tip this much without flinching. Iconic.",
        "You're either very generous or very drunk. Either way, respect.",
        "Every customer after you is a downgrade now.",
        "You tipped like you're trying to get into heaven on a technicality.",
        "Tipping like every server in your past life is watching.",
        "That's the kind of tip people screenshot and send to the group chat.",
        "No hesitation. Didn't even blink. Terrifying.",
        "The next three customers combined won't match this.",
    ], percentage: 0.30),
]

// MARK: - Share Data

/// Button labels — one picked randomly per app launch.
private let shareButtonLabels: [String] = [
    "\u{1F60F} Send this to a bad tipper",
    "\u{1F60F} Tell your cheap friend",
    "\u{1F440} You're thinking of someone right now",
    "\u{1F440} Forward this. You know who.",
    "\u{1F440} One of your friends tips 10%",
    "\u{1F480} Your friend tips on the pre-tax total",
    "\u{1F480} Someone you know still does math",
    "\u{1F480} Share this before your next group dinner",
    "\u{1F480} We all have that one friend",
    "\u{1FAE0} Drag someone into this",
    "\u{1F525} Send before the check comes",
    "\u{1F914} Does your friend tip enough?",
    "\u{1F914} Someone you know is still using a calculator",
    "\u{1F60F} You know exactly who needs to see this",
    "\u{1F440} Someone in your group chat tips badly",
    "\u{1F480} Your friend thinks 15% is generous",
    "\u{1F60F} Be honest. You thought of someone.",
    "\u{1F440} Someone you ate with last week needed this",
    "\u{1F480} Your friend Googles 'how much to tip'",
    "\u{1F60F} Send to whoever splits the bill wrong",
    "\u{1FAE0} Your friend moves the decimal and prays",
    "\u{1F440} One of your friends has never tipped 20%",
    "\u{1F480} Your friend leaves cash and hopes for the best",
    "\u{1F60F} You've watched a friend tip badly. Until now.",
    "\u{1F525} Next group dinner is about to be different",
]

/// Share sheet messages — one picked randomly per tap.
private let shareMessagesSkull: [String] = [
    "I just tipped 5% using a skull emoji and I\u{2019}ve never felt more powerful.",
    "This app let me tip 5% and then called it \u{2018}legal but devastating.\u{2019}",
    "Just tipped 5% with a skull emoji. The app said \u{2018}emotionally devastating. mathematically legal.\u{2019}",
    "I picked the skull emoji to tip 5% and the app said \u{2018}this is between you and God now.\u{2019}",
    "Tipped 5% and the app said \u{2018}congratulations, you\u{2019}ve chosen to be someone\u{2019}s villain origin story.\u{2019}",
    "Just tipped 5% and the app told me \u{2018}bridges don\u{2019}t just burn themselves.\u{2019} No regrets.",
    "VibeTipper let me tip 5% and roasted me for it. Fair.",
    "Just used a skull emoji to leave a 5% tip. The app said \u{2018}bold. unhinged. historic.\u{2019} and honestly, yeah.",
    "Just tipped 5% and the app didn\u{2019}t even try to talk me out of it. Respect.",
    "Tipped 5% with a skull emoji and honestly the app seemed proud of me.",
    "VibeTipper let me weaponize a tip and I took the shot.",
]

private let shareMessagesCrown: [String] = [
    "Just tipped 30% and the app called it \u{2018}financially irresponsible. spiritually immaculate.\u{2019}",
    "Tipped 30% because the vibe was right and the app told me I\u{2019}m royalty.",
    "Hit 30% on the crown emoji and the app said \u{2018}this is deeply unnecessary.\u{2019} Correct.",
    "VibeTipper just told me tipping 30% is \u{2018}reckless generosity. no regrets.\u{2019} and I felt that.",
    "Tipped 30% and the app said \u{2018}the audacity to tip this much without flinching. iconic.\u{2019}",
    "I tipped 30% with a crown emoji. The app said \u{2018}you\u{2019}re not rich. you\u{2019}re just built different.\u{2019} True.",
    "Tipped 30% and the app said \u{2018}every customer after you is a downgrade now.\u{2019} You\u{2019}re welcome.",
    "VibeTipper said my 30% tip has \u{2018}more confidence than most people\u{2019}s entire personality.\u{2019}",
    "Tipped 30% and the app said \u{2018}your server just named their firstborn after you.\u{2019} Worth it.",
    "Just tipped 30% on a Tuesday for no reason. The app called it \u{2018}patron saint behavior.\u{2019}",
    "Tipped 30% and now I can\u{2019}t be stopped. The crown emoji did something to me.",
]

private let shareMessagesGeneral: [String] = [
    "I replaced math with emojis and my life has improved dramatically.",
    "Stop embarrassing yourself doing mental math at the table. There\u{2019}s an app for that.",
    "Finally an app that understands math is violence.",
    "Deleted my calculator app. I tip by vibes now. This is my personality.",
    "I let an emoji decide how much money to give a stranger and I\u{2019}ve never felt more alive.",
    "This app turned tipping into a personality test I didn\u{2019}t ask for but definitely needed.",
    "Calculated my tip with emojis because fractions are for people who paid attention in school.",
    "The future isn\u{2019}t flying cars. It\u{2019}s picking an emoji to calculate your tip.",
    "I just picked an emoji to decide a tip and it roasted me. Best app on my phone.",
    "Nothing reveals character like watching someone pick a tip emoji.",
    "An app just roasted me based on how I tip and I downloaded it voluntarily.",
    "I tip by emoji now and I\u{2019}m not taking questions at this time.",
    "My tipping strategy used to be \u{2018}move the decimal and panic.\u{2019} Now it\u{2019}s emojis. Upgrade.",
]

private func shareMessage(for vibe: VibeOption?) -> String {
    let pool: [String]
    if let vibe {
        let pct = Int(vibe.percentage * 100)
        if pct == 5 {
            pool = shareMessagesSkull
        } else if pct == 30 {
            pool = shareMessagesCrown
        } else {
            pool = shareMessagesGeneral
        }
    } else {
        pool = shareMessagesGeneral
    }
    return pool.randomElement()!
}

// MARK: - Helpers

private let currencyCode = Locale.current.currency?.identifier ?? "USD"

private func formatCurrency(_ value: Double) -> String {
    value.formatted(.currency(code: currencyCode))
}

// MARK: - ContentView

struct ContentView: View {
    // Raw digit string from the number pad, interpreted as cents.
    // Typing "4599" → $45.99
    @State private var rawCents = ""
    @State private var selectedVibe: VibeOption?
    @State private var roundUp = false
    @State private var splitCount = 1
    @FocusState private var isBillFocused: Bool

    // Current caption per vibe — refreshed on every tap
    @State private var pickedCaptions: [String: String] = [:]
    // Tracks which captions have been shown per emoji this session (resets when exhausted)
    @State private var seenCaptions: [String: Set<String>] = [:]
    // Incremented on each tap to give the caption Text a unique id for fade animation
    @State private var captionTapCount = 0

    // Bounce animation state for emoji tap feedback
    @State private var tappedEmoji: String?
    // Skull shake animation
    @State private var skullShakeCount = 0
    // Crown glow animation
    @State private var crownGlowing = false

    // Share button label picked once on app launch
    @State private var shareButtonLabel = ""

    // Tip jar sheet
    @State private var showTipJar = false

    // Receipt preview overlay
    @State private var receiptPreviewImage: UIImage?
    @State private var showReceiptPreview = false

    // Review prompt tracking (persisted across launches)
    @AppStorage("tipCalcCount") private var calcCount = 0
    @AppStorage("lastReviewedVersion") private var lastReviewedVersion = ""
    @Environment(\.requestReview) private var requestReview

    // MARK: Easter Eggs

    /// Maps bill amounts (in cents) to alternating phrase pairs.
    private static let easterEggs: [Int: [String]] = [
        7:        ["🍸 The name's Tipper. VibeTipper.", "License to tip. 🔫"],
        42:       ["The answer to life, the universe, and everything. 🌌", "We have the answer. We're still working on the question."],
        314:      ["🥧", "3.141592653589793238462643383279... just one more feature of this calculator.", "What an irrational number to tip on."],
        666:      ["Let's just... add a tip and move on. 😶", "We're sure it's just a coincidence. 🫣", "Just add the tip and this number goes away. 😅"],
        670:      ["Six seeeevven. 6️⃣7️⃣", "IYKYK."],
        1300:     ["Taylor? 👀", "✍️ 13. You know why.", "Swiftie detected. 💃🎤"],
        1776:     ["🇺🇸🦅🎆🗽🎆🦅🇺🇸", "🦅🇺🇸 AMERICA 🇺🇸🦅", "🫡 🇺🇸"],
        1984:     ["Tip recorded. For your protection. 👁️", "Thoughtcrime: tipping under 15%.", "2 + 2 ≠ 5"],
        3372:     ["🏔️ 3,372m. That's how tall Mt. Cook is. 🇳🇿", "🏔️ 3,372m. That's how tall Aoraki is. You're welcome. 🇳🇿"],
        6969:     ["Nice.", "The app is blushing."],
        8008:     ["Ah yes. The classic. 🙃", "Either a coincidence, or your humor peaked in 8th grade math."],
        20310:    ["🏔️ 20,310 ft. That's how tall Denali/Mt. McKinley is. You're welcome.", "🏔️ Highest tip in North America."],
        42069:    ["Elon?", "This bill is a little higher than usual.", "Sir this is a tip calculator."],
        8675309:  ["Jenny?", "For a good tip, call 867-5309."],
        1234567:  ["You can count! ⭐", "Sequential. Methodical. Impressive. 🧮"],
        7425765:  ["Never gonna give you up.", "Share this. Trust us."],
        9999999:  ["You may have mistaken us for your mortgage calculator. 🏠", "You're trusting US with these kinds of numbers? 😅"],
    ]

    /// The active easter egg phrases for the current bill amount, if any.
    private var activeEasterEgg: [String]? {
        let cents = Int(rawCents) ?? 0
        return Self.easterEggs[cents]
    }

    /// Whether the current bill triggers the rickroll easter egg.
    private var isRickroll: Bool {
        (Int(rawCents) ?? 0) == 7425765
    }

    // MARK: Derived values

    private var billAmount: Double {
        Double(Int(rawCents) ?? 0) / 100.0
    }

    private var hasBill: Bool { billAmount > 0 }
    private var showResults: Bool { hasBill && selectedVibe != nil }

    private var tipAmount: Double {
        guard let vibe = selectedVibe, hasBill else { return 0 }
        let baseTip = billAmount * vibe.percentage
        guard roundUp else { return baseTip }
        // Bump tip so the total lands on the next whole dollar
        let roundedTotal = ceil(billAmount + baseTip)
        return roundedTotal - billAmount
    }

    private var totalAmount: Double { billAmount + tipAmount }

    private var perPersonAmount: Double {
        totalAmount / Double(max(splitCount, 1))
    }

    // MARK: Body

    var body: some View {
        ZStack {
            // Main app content
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 18) {
                        headerSection
                        billInputSection
                        emojiGridSection

                        if showResults {
                            resultsCard
                                .transition(.asymmetric(
                                    insertion: .opacity.combined(with: .move(edge: .bottom)),
                                    removal: .opacity
                                ))
                            controlsSection
                                .transition(.opacity)
                        }

                        // Push share button to the bottom of the visible area
                        // when content is short, but let it scroll naturally
                        // when content fills the screen
                        Spacer(minLength: 20)

                        shareButton
                            .padding(.bottom, 16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .frame(minHeight: geo.size.height)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(Color(.systemGroupedBackground))
            .animation(.easeInOut(duration: 0.3), value: showResults)
            .animation(.easeInOut(duration: 0.2), value: roundUp)
            .animation(.easeInOut(duration: 0.2), value: splitCount)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isBillFocused = false }
                }
            }
            .onAppear {
                // Seed initial captions so there's something to show before first tap
                if pickedCaptions.isEmpty {
                    for option in vibeOptions {
                        pickNextCaption(for: option)
                    }
                }
                // Pick a random share button label for this session
                if shareButtonLabel.isEmpty {
                    shareButtonLabel = shareButtonLabels.randomElement()!
                }
            }
            .sheet(isPresented: $showTipJar) {
                TipJarView()
            }

            // Receipt preview overlay — completely separate from main view's animation modifiers
            if showReceiptPreview, let img = receiptPreviewImage {
                receiptPreviewLayer(image: img)
            }
        }
    }

    // MARK: - Receipt Preview Layer

    @ViewBuilder
    private func receiptPreviewLayer(image: UIImage) -> some View {
        ZStack {
            // Opaque dark background — blocks all interaction with main view
            Color(red: 0.11, green: 0.11, blue: 0.12)
                .ignoresSafeArea()
                .onTapGesture { } // Absorb taps so nothing passes through

            // Receipt image — centered, fills most of the screen
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(.horizontal, 24)
                .padding(.top, 60)
                .padding(.bottom, 100)

            // Share button — pinned to bottom
            VStack {
                Spacer()
                Button {
                    shareFromReceiptPreview()
                } label: {
                    Text("Share")
                        .font(.headline)
                        .foregroundColor(Color(red: 0.11, green: 0.11, blue: 0.12))
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(red: 1.0, green: 0.627, blue: 0.188))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }

            // X close button — pinned to top right
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismissReceiptPreview()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.15))
                                .frame(width: 32, height: 32)
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                    }
                    .padding(.top, 16)
                    .padding(.trailing, 16)
                }
                Spacer()
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 4) {
                Text("VibeTipper")
                    .font(.system(size: 30, weight: .bold, design: .rounded))

                Text("Percentages are boring. Vibes are faster.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)

            Button {
                showTipJar = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About and tip jar")
        }
        .padding(.top, 0)
    }

    // MARK: - Bill Input

    private var billInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What was the tab?")
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)

            // Cents-based input: user types digits, display formats as currency
            ZStack(alignment: .leading) {
                // Placeholder
                if rawCents.isEmpty {
                    Text("$0.00")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.quaternary)
                }

                // Formatted amount
                if !rawCents.isEmpty {
                    Text(formatCurrency(billAmount))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                }

                // Invisible input field captures number pad keystrokes
                TextField("", text: $rawCents)
                    .keyboardType(.numberPad)
                    .focused($isBillFocused)
                    .foregroundStyle(.clear)
                    .tint(.clear)
                    .accessibilityLabel("Bill amount")
                    .accessibilityValue(rawCents.isEmpty ? "empty" : formatCurrency(billAmount))
                    .onChange(of: rawCents) { _, newValue in
                        // Keep only digits, cap at 7 ($99,999.99 max)
                        let filtered = String(newValue.filter(\.isNumber).prefix(7))
                        if filtered != newValue { rawCents = filtered }
                    }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { isBillFocused = true }
        }
        .padding(14)
        .background(cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color(.systemGray4), lineWidth: 1)
        )
    }

    // MARK: - Emoji Grid

    private var emojiGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pick the vibe")
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                spacing: 10
            ) {
                ForEach(vibeOptions) { option in
                    emojiButton(for: option)
                }
            }
            // Haptic feedback is triggered per-emoji in emojiButton(for:)

            // Show the selected vibe's randomized caption below the grid.
            // Easter egg bill amounts override the caption with their own phrase.
            if let vibe = selectedVibe {
                let displayCaption: String? = {
                    if let egg = activeEasterEgg {
                        // Show the current easter egg phrase, or the first if none picked yet
                        return pickedCaptions[vibe.id].flatMap { egg.contains($0) ? $0 : nil } ?? egg[0]
                    }
                    return pickedCaptions[vibe.id]
                }()
                if let caption = displayCaption {
                    Text(caption)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 16)
                        .transition(.opacity)
                        .id("\(vibe.id)-\(captionTapCount)-\(rawCents)")
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedVibe)
    }

    private func emojiButton(for option: VibeOption) -> some View {
        let isSelected = selectedVibe == option
        let isBouncing = tappedEmoji == option.id

        return Button {
            selectedVibe = option
            // Differentiated haptic per emoji
            playHaptic(for: option)
            // Pick a fresh caption on every tap
            pickNextCaption(for: option)
            captionTapCount += 1
            // Trigger bounce
            tappedEmoji = option.id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                tappedEmoji = nil
            }
            // Skull shake
            let pct = Int(option.percentage * 100)
            if pct == 5 {
                withAnimation(.linear(duration: 0.07).repeatCount(5, autoreverses: true)) {
                    skullShakeCount += 1
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    skullShakeCount = 0
                }
            }
            // Crown glow
            if pct == 30 {
                crownGlowing = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    crownGlowing = false
                }
            }
            // Track tip calculations for review prompt
            if hasBill {
                calcCount += 1
                checkForReview()
            }
        } label: {
            let thisPct = Int(option.percentage * 100)
            VStack(spacing: 4) {
                let isSkull = option.emoji == "\u{1F480}"
                let isCrown = thisPct == 30
                Text(option.emoji)
                    .font(.system(size: isSkull ? 67 : 60))
                    .frame(height: 68) // Fixed height keeps all tiles the same size
                    .offset(x: isSkull && skullShakeCount > 0 ? (skullShakeCount % 2 == 0 ? -6 : 6) : 0)
                Text("\(thisPct)%")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        thisPct == 30 && crownGlowing
                            ? Color(red: 1.0, green: 0.7, blue: 0.15)
                            : (isSelected ? Color.accentColor : Color(.tertiarySystemGroupedBackground))
                    )
                    .animation(.easeOut(duration: 0.5), value: crownGlowing)
            )
            .scaleEffect(isBouncing ? 1.15 : (isSelected ? 1.05 : 1.0))
            .animation(.spring(response: 0.25, dampingFraction: 0.4), value: isBouncing)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(pickedCaptions[option.id] ?? option.captions[0]), \(Int(option.percentage * 100)) percent tip")
    }

    // MARK: - Results Card

    private var resultsCard: some View {
        VStack(spacing: 16) {
            resultRow("Tip", value: tipAmount)

            Divider()

            // Total tab — the hero output
            HStack {
                Text("Total tab")
                    .font(.headline)
                Spacer()
                Text(formatCurrency(totalAmount))
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.accentColor)
                    .contentTransition(.numericText())
            }

            if splitCount > 1 {
                Divider()
                resultRow("Per person", value: perPersonAmount)
            }
        }
        .padding(20)
        .background(cardBackground)
    }

    private func resultRow(_ label: String, value: Double) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(formatCurrency(value))
                .font(.title3.weight(.semibold).monospacedDigit())
                .contentTransition(.numericText())
        }
    }

    // MARK: - Controls

    private var controlsSection: some View {
        VStack(spacing: 16) {
            // Toggle with muted label to match "Tip" style
            Toggle(isOn: $roundUp) {
                Text("Round total up")
                    .foregroundStyle(.secondary)
            }
            .tint(.accentColor)

            Divider()

            // Split picker with orange-accented selected state
            HStack {
                Text("Split the tab")
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 6) {
                    ForEach(1...4, id: \.self) { n in
                        Button {
                            splitCount = n
                        } label: {
                            Text(n == 1 ? "Solo" : "\(n)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(splitCount == n ? .white : .secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(splitCount == n ? Color.accentColor : Color(.tertiarySystemGroupedBackground))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(width: 200)
            }
        }
        .padding(20)
        .background(cardBackground)
    }

    // MARK: - Share Button

    private var shareButton: some View {
        let contextualLabel = (hasBill && selectedVibe != nil)
            ? "\u{1F440} Share your receipt"
            : shareButtonLabel

        return Button {
            shareApp()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 13))
                Text(contextualLabel)
                    .font(.system(size: 14))
            }
            .foregroundStyle(Color(.tertiaryLabel))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func shareApp() {
        // When bill + emoji are set, show receipt preview first
        if let vibe = selectedVibe, hasBill,
           let caption = pickedCaptions[vibe.id],
           let image = generateReceiptImage(
               vibe: vibe,
               caption: caption,
               bill: billAmount,
               tip: tipAmount,
               total: totalAmount,
               splitCount: splitCount,
               perPerson: perPersonAmount,
               roundUp: roundUp
           ) {
            receiptPreviewImage = image
            showReceiptPreview = true
            return
        }

        // No bill or no emoji — share text + URL directly
        if isRickroll {
            let message = "I just put a $74,000 restaurant bill into a tip calculator and I think I broke it."
            let url = "<https://m.youtube.com/watch?v=dQw4w9WgXcQ>"
            showActivitySheet(items: [message, url])
        } else {
            let message = shareMessage(for: selectedVibe)
            let url = URL(string: "https://apps.apple.com/app/id6760338932")!
            showActivitySheet(items: [message, url])
        }
    }

    private func dismissReceiptPreview() {
        showReceiptPreview = false
        receiptPreviewImage = nil
    }

    private func shareFromReceiptPreview() {
        guard let image = receiptPreviewImage else { return }

        // Rickroll easter egg overrides the share message and URL
        let message: String
        let shareURL: Any
        if isRickroll {
            message = "I just put a $74,000 restaurant bill into a tip calculator and I think I broke it."
            shareURL = "<https://m.youtube.com/watch?v=dQw4w9WgXcQ>" as String
        } else {
            message = shareMessage(for: selectedVibe)
            shareURL = URL(string: "https://apps.apple.com/app/id6760338932")!
        }

        // Save image as a temporary PNG file — Messages and other extensions
        // require a file URL rather than a raw UIImage to attach images
        var items: [Any] = []
        var tempFileURL: URL?

        if let pngData = image.pngData() {
            let filename = "vibetipper_receipt_\(Int(Date().timeIntervalSince1970)).png"
            let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
            do {
                try pngData.write(to: fileURL)
                items.append(fileURL)
                tempFileURL = fileURL
            } catch {
                // Fall back to no image
            }
        }

        items.append(message)
        items.append(shareURL)

        showActivitySheet(items: items) { [self] in
            dismissReceiptPreview()
            // Delay temp file cleanup so share extensions finish processing
            if let tempFileURL {
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 2) {
                    try? FileManager.default.removeItem(at: tempFileURL)
                }
            }
        }
    }

    private func showActivitySheet(items: [Any], onComplete: (() -> Void)? = nil) {
        let activityVC = UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )

        activityVC.completionWithItemsHandler = { _, _, _, _ in
            DispatchQueue.main.async {
                onComplete?()
            }
        }

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }

        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }

        activityVC.popoverPresentationController?.sourceView = topVC.view
        activityVC.popoverPresentationController?.sourceRect = CGRect(
            x: topVC.view.bounds.midX, y: topVC.view.bounds.maxY - 50,
            width: 0, height: 0
        )

        topVC.present(activityVC, animated: true)
    }

    // MARK: - Receipt Image Generator

    private func generateReceiptImage(
        vibe: VibeOption,
        caption: String,
        bill: Double,
        tip: Double,
        total: Double,
        splitCount: Int,
        perPerson: Double,
        roundUp: Bool
    ) -> UIImage? {
        let width: CGFloat = 1080
        let height: CGFloat = 1920
        let size = CGSize(width: width, height: height)

        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            let ctx = context.cgContext

            // Colors
            let bgColor = UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0)
            let white = UIColor.white
            let mutedGray = UIColor(white: 0.45, alpha: 1.0)
            let dividerColor = UIColor(white: 0.35, alpha: 1.0)
            let accentOrange = UIColor(red: 1.0, green: 0.627, blue: 0.188, alpha: 1.0)

            // Background
            bgColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let hPadding: CGFloat = 80
            let contentWidth = width - hPadding * 2

            // Fonts
            let titleFont = UIFont.systemFont(ofSize: 64, weight: .bold)
            let emojiFont = UIFont.systemFont(ofSize: 300)
            let percentFont = UIFont.systemFont(ofSize: 56, weight: .bold)
            let captionFont: UIFont = {
                let baseSize: CGFloat = 42
                let maxLines = 4
                let lineHeight = baseSize * 1.35
                let maxCaptionHeight = lineHeight * CGFloat(maxLines)
                var fontSize = baseSize
                while fontSize > 28 {
                    let font = UIFont.systemFont(ofSize: fontSize, weight: .medium)
                    let attr: [NSAttributedString.Key: Any] = [.font: font]
                    let boundingRect = (caption as NSString).boundingRect(
                        with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: attr,
                        context: nil
                    )
                    if boundingRect.height <= maxCaptionHeight {
                        return font
                    }
                    fontSize -= 2
                }
                return UIFont.systemFont(ofSize: fontSize, weight: .medium)
            }()
            let labelFont = UIFont.systemFont(ofSize: 40, weight: .regular)
            let valueFont = UIFont.systemFont(ofSize: 40, weight: .semibold)
            let totalLabelFont = UIFont.systemFont(ofSize: 46, weight: .bold)
            let totalValueFont = UIFont.systemFont(ofSize: 46, weight: .bold)
            let footerFont = UIFont.systemFont(ofSize: 32, weight: .regular)

            let percentageInt = Int(vibe.percentage * 100)
            let percentStr = "\(percentageInt)%" as NSString

            // Measure caption height
            let captionParagraph = NSMutableParagraphStyle()
            captionParagraph.alignment = .center
            captionParagraph.lineSpacing = 8
            let captionMeasureAttr: [NSAttributedString.Key: Any] = [.font: captionFont]
            let captionBounds = (caption as NSString).boundingRect(
                with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: captionMeasureAttr,
                context: nil
            )
            let captionHeight = ceil(captionBounds.height)

            // Section measurements
            let titleHeight: CGFloat = 70
            let dividerHeight: CGFloat = 1
            let emojiHeight: CGFloat = 340
            let percentHeight: CGFloat = 64
            let lineItemHeight: CGFloat = 56
            let lineItemCount: CGFloat = splitCount > 1 ? 4 : 3
            let lineItemsTotal = lineItemHeight * lineItemCount
            let footerLineHeight: CGFloat = 42

            // Tighter spacing
            let sectionGap: CGFloat = 36
            let smallGap: CGFloat = 20

            let totalContentHeight = titleHeight
                + sectionGap + dividerHeight
                + sectionGap + emojiHeight
                + smallGap + percentHeight
                + smallGap + captionHeight
                + sectionGap + dividerHeight
                + sectionGap + lineItemsTotal
                + sectionGap + dividerHeight
                + sectionGap + footerLineHeight + smallGap + footerLineHeight + smallGap + footerLineHeight

            var y = (height - totalContentHeight) / 2

            // -- Draw title --
            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: titleFont,
                .foregroundColor: white
            ]
            let titleStr = "VibeTipper" as NSString
            let titleSize = titleStr.size(withAttributes: titleAttr)
            titleStr.draw(
                at: CGPoint(x: (width - titleSize.width) / 2, y: y),
                withAttributes: titleAttr
            )
            y += titleHeight + sectionGap

            // -- Divider --
            dividerColor.setFill()
            ctx.fill(CGRect(x: hPadding, y: y, width: contentWidth, height: dividerHeight))
            y += dividerHeight + sectionGap

            // -- Emoji (large, prominent) --
            let emojiAttr: [NSAttributedString.Key: Any] = [.font: emojiFont]
            let emojiStr = vibe.emoji as NSString
            let emojiSize = emojiStr.size(withAttributes: emojiAttr)
            emojiStr.draw(
                at: CGPoint(x: (width - emojiSize.width) / 2, y: y + (emojiHeight - emojiSize.height) / 2),
                withAttributes: emojiAttr
            )
            y += emojiHeight + smallGap

            // -- Percentage label in orange --
            let percentAttr: [NSAttributedString.Key: Any] = [
                .font: percentFont,
                .foregroundColor: accentOrange
            ]
            let percentSize = percentStr.size(withAttributes: percentAttr)
            percentStr.draw(
                at: CGPoint(x: (width - percentSize.width) / 2, y: y),
                withAttributes: percentAttr
            )
            y += percentHeight + smallGap

            // -- Caption (no outer quotes) --
            let captionDrawAttr: [NSAttributedString.Key: Any] = [
                .font: captionFont,
                .foregroundColor: white,
                .paragraphStyle: captionParagraph
            ]
            let captionRect = CGRect(x: hPadding, y: y, width: contentWidth, height: captionHeight + 10)
            (caption as NSString).draw(in: captionRect, withAttributes: captionDrawAttr)
            y += captionHeight + sectionGap

            // -- Divider --
            dividerColor.setFill()
            ctx.fill(CGRect(x: hPadding, y: y, width: contentWidth, height: dividerHeight))
            y += dividerHeight + sectionGap

            // -- Receipt line items --
            func drawLineItem(label: String, value: String, labelColor: UIColor, valueColor: UIColor, labelF: UIFont, valueF: UIFont, atY: CGFloat) {
                let lAttr: [NSAttributedString.Key: Any] = [.font: labelF, .foregroundColor: labelColor]
                let vAttr: [NSAttributedString.Key: Any] = [.font: valueF, .foregroundColor: valueColor]
                (label as NSString).draw(at: CGPoint(x: hPadding, y: atY), withAttributes: lAttr)
                let vSize = (value as NSString).size(withAttributes: vAttr)
                (value as NSString).draw(
                    at: CGPoint(x: width - hPadding - vSize.width, y: atY),
                    withAttributes: vAttr
                )
            }

            drawLineItem(
                label: "Bill", value: formatCurrency(bill),
                labelColor: mutedGray, valueColor: white,
                labelF: labelFont, valueF: valueFont, atY: y
            )
            y += lineItemHeight

            drawLineItem(
                label: roundUp ? "Tip (\(percentageInt)% + rounded up)" : "Tip (\(percentageInt)%)", value: formatCurrency(tip),
                labelColor: mutedGray, valueColor: white,
                labelF: labelFont, valueF: valueFont, atY: y
            )
            y += lineItemHeight

            drawLineItem(
                label: "Total", value: formatCurrency(total),
                labelColor: white, valueColor: accentOrange,
                labelF: totalLabelFont, valueF: totalValueFont, atY: y
            )
            y += lineItemHeight

            if splitCount > 1 {
                drawLineItem(
                    label: "Per person (\u{00F7}\(splitCount))", value: formatCurrency(perPerson),
                    labelColor: mutedGray, valueColor: white,
                    labelF: labelFont, valueF: valueFont, atY: y
                )
                y += lineItemHeight
            }

            y += sectionGap

            // -- Divider --
            dividerColor.setFill()
            ctx.fill(CGRect(x: hPadding, y: y, width: contentWidth, height: dividerHeight))
            y += dividerHeight + sectionGap

            // -- Footer: three lines --
            let footerAttr: [NSAttributedString.Key: Any] = [
                .font: footerFont,
                .foregroundColor: mutedGray
            ]

            let line1 = "Percentages are boring. Vibes are faster." as NSString
            let line1Size = line1.size(withAttributes: footerAttr)
            line1.draw(
                at: CGPoint(x: (width - line1Size.width) / 2, y: y),
                withAttributes: footerAttr
            )
            y += footerLineHeight + smallGap

            let line2 = "Search VibeTipper on the App Store" as NSString
            let line2Size = line2.size(withAttributes: footerAttr)
            line2.draw(
                at: CGPoint(x: (width - line2Size.width) / 2, y: y),
                withAttributes: footerAttr
            )
            y += footerLineHeight + smallGap

            let line3 = "It\u{2019}s free." as NSString
            let line3Size = line3.size(withAttributes: footerAttr)
            line3.draw(
                at: CGPoint(x: (width - line3Size.width) / 2, y: y),
                withAttributes: footerAttr
            )
        }
    }

    private func checkForReview() {
        guard calcCount >= 100 else { return }
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        guard lastReviewedVersion != currentVersion else { return }
        lastReviewedVersion = currentVersion
        // Brief delay so user sees their results first
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            requestReview()
        }
    }

    /// Pick a random unseen caption for the given vibe.
    /// Resets the seen list when all captions have been shown.
    /// Easter egg bill amounts override with their own phrase list.
    private func pickNextCaption(for option: VibeOption) {
        // Easter egg override — cycle through the egg's phrases
        if let egg = activeEasterEgg {
            let current = pickedCaptions[option.id]
            if let current, let idx = egg.firstIndex(of: current) {
                // Advance to next phrase in the list
                pickedCaptions[option.id] = egg[(idx + 1) % egg.count]
            } else {
                pickedCaptions[option.id] = egg[0]
            }
            return
        }

        var seen = seenCaptions[option.id] ?? []
        // Reset if all captions have been shown
        if seen.count >= option.captions.count {
            seen = []
        }
        let available = option.captions.filter { !seen.contains($0) }
        let pick = available.randomElement()!
        seen.insert(pick)
        seenCaptions[option.id] = seen
        pickedCaptions[option.id] = pick
    }

    private func playHaptic(for option: VibeOption) {
        let pct = Int(option.percentage * 100)
        switch pct {
        case 5:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case 15:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case 18:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case 20:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case 25:
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        case 30:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        default:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    // MARK: - Shared Styles

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground))
    }
}

// MARK: - Tip Jar Data

/// Tip jar tier definition
private struct TipJarTier: Identifiable {
    let id: String // StoreKit product ID
    let emoji: String
    let label: String
    let thankYouMessages: [String]
}

private let tipJarTiers: [TipJarTier] = [
    .init(
        id: "com.manderson.vibetipper.nice",
        emoji: "\u{1F642}",
        label: "Nice",
        thankYouMessages: [
            "Genuinely appreciated. No really.",
            "A warm 'thank you' in tip form.",
            "You just made a developer smile.",
            "Small tip. Big energy. Thank you.",
            "This is the 'I see you' tip. Seen.",
        ]
    ),
    .init(
        id: "com.manderson.vibetipper.amazing",
        emoji: "\u{1F929}",
        label: "Amazing",
        thankYouMessages: [
            "Above and beyond. Like genuinely.",
            "This tip has more confidence than most people's personality.",
            "You didn't have to. You did anyway. Respect.",
            "The kind of support that keeps indie apps alive.",
            "This just made a developer's entire week. Not exaggerating.",
        ]
    ),
    .init(
        id: "com.manderson.vibetipper.legendary",
        emoji: "\u{1F451}",
        label: "Legendary",
        thankYouMessages: [
            "You just tipped the developer \u{1F451}. Legendary behavior.",
            "Financially irresponsible. Spiritually immaculate.",
            "The audacity to tip this much without flinching. Iconic.",
            "This developer is now emotionally attached to you.",
            "You're the reason indie apps exist. Seriously.",
        ]
    ),
]

// MARK: - Tip Jar Rotating Lines

private let creditSublines: [String] = [
    "Fueled by coffee and questionable decisions.",
    "Built at restaurants. Obviously.",
    "Probably tipping \u{1F451} somewhere right now.",
    "Still can't calculate tips in his head.",
    "Made this instead of doing math at dinner.",
    "Will accept tips in emoji form. Oh wait.",
    "The irony of a tip calculator with a tip jar is not lost on me.",
    "Built this app. Still tips 20%. Mostly.",
    "If this app made you laugh once, that's enough. But also, tips.",
    "Tested this app by going out to eat. A lot.",
]

private let tipJarFooterLines: [String] = [
    "No pressure. Seriously. The app is free forever.",
    "This won't unlock anything. It's just nice.",
    "Totally optional. Like tipping. Wait.",
    "Zero guilt. Zero obligations. Just vibes.",
    "The app works the same either way. Promise.",
    "Think of it as tipping your tip calculator.",
    "You already tipped your server. Why not.",
    "No features are hiding behind this. It's just gratitude.",
    "Optional. Like dessert. But cheaper.",
    "This is the only tip today where no math is required.",
]

// MARK: - TipJarView

struct TipJarView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var products: [Product] = []
    @State private var loadFailed = false
    @State private var isLoading = true
    @State private var purchasingProductID: String?

    // Thank-you overlay
    @State private var thankYouMessage: String?
    @State private var thankYouEmoji: String?
    @State private var showThankYou = false
    @State private var showConfetti = false

    // Rotating lines — picked once per screen open
    @State private var creditSubline = ""
    @State private var footerLine = ""

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                ScrollView {
                    VStack(spacing: 0) {
                        // Small top gap below Done button
                        Spacer(minLength: 0)
                            .frame(height: 12)

                        // Main content block — all centered
                        VStack(spacing: 0) {
                            // Header — exact match of main screen
                            VStack(spacing: 4) {
                                Text("VibeTipper")
                                    .font(.system(size: 30, weight: .bold, design: .rounded))

                                Text("Percentages are boring. Vibes are faster.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            // Credit + rotating subline
                            VStack(spacing: 5) {
                                Text("Made by akmca1567")
                                    .font(.body)
                                    .foregroundStyle(Color(.tertiaryLabel))

                                Text(creditSubline)
                                    .font(.subheadline)
                                    .foregroundStyle(Color(.quaternaryLabel))
                                    .multilineTextAlignment(.center)
                            }
                            .padding(.top, 20)

                            // Tip section header — muted gray
                            VStack(spacing: 5) {
                                Text("Tip Your Developer")
                                    .font(.callout)
                                    .fontWeight(.regular)
                                    .foregroundColor(.gray)

                                Text("Pick a vibe for the person who built this.")
                                    .font(.subheadline)
                                    .foregroundStyle(Color(.tertiaryLabel))
                            }
                            .padding(.top, 28)

                            // Tip options or error state
                            Group {
                                if isLoading {
                                    ProgressView()
                                        .padding(.vertical, 40)
                                } else if loadFailed || products.isEmpty {
                                    Text("Tip jar unavailable right now. Check back later!")
                                        .font(.body)
                                        .foregroundStyle(Color(.tertiaryLabel))
                                        .multilineTextAlignment(.center)
                                        .padding(.vertical, 40)
                                } else {
                                    VStack(spacing: 12) {
                                        ForEach(tipJarTiers) { tier in
                                            if let product = products.first(where: { $0.id == tier.id }) {
                                                tipButton(tier: tier, product: product)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.top, 16)

                            // Rotating footer line below tip options
                            Text(footerLine)
                                .font(.subheadline)
                                .foregroundStyle(Color(.quaternaryLabel))
                                .multilineTextAlignment(.center)
                                .padding(.top, 16)
                        }
                        .frame(maxWidth: .infinity)

                        // Flexible bottom spacer
                        Spacer(minLength: 20)
                            .frame(maxHeight: .infinity)

                        // Version number pinned to bottom
                        Text("Version \(appVersion)")
                            .font(.caption2)
                            .foregroundStyle(Color(.quaternaryLabel))
                            .padding(.bottom, 16)
                    }
                    .padding(.horizontal, 20)
                    .frame(minHeight: geo.size.height)
                }

                // Done button — plain orange text, no toolbar, no pill
                Button {
                    dismiss()
                } label: {
                    Text("Done")
                        .font(.body)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .padding(.top, 14)
                .padding(.trailing, 20)
            }
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await loadProducts()
        }
        .onAppear {
            creditSubline = creditSublines.randomElement()!
            footerLine = tipJarFooterLines.randomElement()!
        }
        .overlay {
            if showThankYou {
                thankYouOverlay
                    .transition(.opacity)
            }
        }
        .overlay {
            if showConfetti {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showThankYou)
    }

    // MARK: - Tip Button

    private func tipButton(tier: TipJarTier, product: Product) -> some View {
        let isPurchasing = purchasingProductID == tier.id

        return Button {
            Task { await purchase(product: product, tier: tier) }
        } label: {
            HStack(spacing: 14) {
                Text(tier.emoji)
                    .font(.system(size: 40))

                VStack(alignment: .leading, spacing: 2) {
                    Text(tier.label)
                        .font(.headline)
                    Text(product.displayPrice)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isPurchasing {
                    ProgressView()
                        .tint(.white)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(.systemGray4), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isPurchasing)
        .accessibilityLabel("\(tier.label) tip, \(product.displayPrice)")
    }

    // MARK: - Thank You Overlay

    private var thankYouOverlay: some View {
        ZStack {
            Color.black.opacity(0.75)
                .ignoresSafeArea()
                .onTapGesture { showThankYou = false; showConfetti = false }

            VStack(spacing: 16) {
                Text(thankYouEmoji ?? "\u{1F451}")
                    .font(.system(size: 60))

                Text(thankYouMessage ?? "Thank you!")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)

                Button {
                    showThankYou = false
                    showConfetti = false
                } label: {
                    Text("Done")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.accentColor)
                        )
                }
                .padding(.top, 4)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .padding(.horizontal, 40)
        }
    }

    // MARK: - StoreKit

    private func loadProducts() async {
        do {
            let productIDs = tipJarTiers.map(\.id)
            let fetched = try await Product.products(for: productIDs)
            await MainActor.run {
                products = fetched.sorted { a, b in
                    a.price < b.price
                }
                isLoading = false
                loadFailed = fetched.isEmpty
            }
        } catch {
            await MainActor.run {
                isLoading = false
                loadFailed = true
            }
        }
    }

    private func purchase(product: Product, tier: TipJarTier) async {
        await MainActor.run { purchasingProductID = product.id }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                // Finish the transaction regardless of verification
                let transaction = try verification.payloadValue
                await transaction.finish()

                await MainActor.run {
                    purchasingProductID = nil
                    thankYouEmoji = tier.emoji
                    thankYouMessage = tier.thankYouMessages.randomElement()!
                    showThankYou = true
                    // Confetti only for Legendary tier
                    if tier.id == "com.manderson.vibetipper.legendary" {
                        showConfetti = true
                    }
                }

                // Auto-dismiss after 4 seconds
                try? await Task.sleep(for: .seconds(4))
                await MainActor.run {
                    if showThankYou { showThankYou = false }
                    showConfetti = false
                }

            case .userCancelled:
                await MainActor.run { purchasingProductID = nil }

            case .pending:
                await MainActor.run { purchasingProductID = nil }

            @unknown default:
                await MainActor.run { purchasingProductID = nil }
            }
        } catch {
            await MainActor.run { purchasingProductID = nil }
        }
    }
}

// MARK: - Confetti View

struct ConfettiView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false

        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: UIScreen.main.bounds.midX, y: -20)
        emitter.emitterSize = CGSize(width: UIScreen.main.bounds.width, height: 1)
        emitter.emitterShape = .line

        let colors: [UIColor] = [
            UIColor(red: 1.0, green: 0.627, blue: 0.188, alpha: 1.0), // App orange
            UIColor(red: 1.0, green: 0.75, blue: 0.2, alpha: 1.0),    // Gold
            UIColor(red: 1.0, green: 0.85, blue: 0.4, alpha: 1.0),    // Light gold
            UIColor(red: 0.95, green: 0.55, blue: 0.1, alpha: 1.0),   // Deep orange
            UIColor(red: 1.0, green: 0.9, blue: 0.5, alpha: 1.0),     // Yellow gold
        ]

        emitter.emitterCells = colors.map { color in
            let cell = CAEmitterCell()
            cell.birthRate = 25
            cell.lifetime = 3.0
            cell.velocity = 200
            cell.velocityRange = 80
            cell.emissionLongitude = .pi // Downward
            cell.emissionRange = 0.4
            cell.spin = 3.0
            cell.spinRange = 4.0
            cell.scale = 0.07
            cell.scaleRange = 0.04
            cell.alphaSpeed = -0.4
            cell.color = color.cgColor

            // Small rectangle shape
            let size = CGSize(width: 12, height: 8)
            let renderer = UIGraphicsImageRenderer(size: size)
            cell.contents = renderer.image { ctx in
                color.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
            }.cgImage

            return cell
        }

        view.layer.addSublayer(emitter)

        // Stop emitting after 2 seconds, let existing particles fade out
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            emitter.birthRate = 0
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

// MARK: - Previews

#Preview("VibeTipper") {
    ContentView()
}

#Preview("Tip Jar") {
    TipJarView()
}
