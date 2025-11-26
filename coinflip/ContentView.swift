import SwiftUI

struct ContentView: View {
    // MARK: - State Properties
    @State private var rotation: Double = 0.0
    @State private var isAnimating: Bool = false
    @State private var result: String = ""
    @State private var flipHistory: [Bool] = [] // true for heads, false for tails
    @State private var maxRecords: Int = 10
    @State private var showPopup: Bool = false
    @State private var isCountMode: Bool = true

    // Computed properties for counts to keep the view body clean
    var headsCount: Int {
        flipHistory.filter { $0 }.count
    }

    var tailsCount: Int {
        flipHistory.filter { !$0 }.count
    }
    
    // Private computed property to determine which face of the coin is visible
    private var isFrontFacing: Bool {
        let remainder = rotation.truncatingRemainder(dividingBy: 360)
        // If the remainder is negative, add 360 to bring it into the 0-360 range
        let angle = remainder < 0 ? remainder + 360 : remainder
        // The front face is visible when the angle is between 270 and 90 degrees.
        return angle < 90 || angle > 270
    }

    // MARK: - Body
    var body: some View {
        ZStack {
            // A rich, full-screen gradient background
            LinearGradient(
                gradient: Gradient(colors: [Color(red: 0.1, green: 0.3, blue: 0.2), Color(red: 0.2, green: 0.5, blue: 0.3)]),
                startPoint: .top,
                endPoint: .bottom
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 20) {
                // Top control bar for enabling count mode
                HStack {
                    Spacer()
                    Button(action: {
                        isCountMode.toggle()
                        if !isCountMode {
                            flipHistory.removeAll()
                            result = ""
                        }
                    }) {
                        Label(
                            title: { Text(isCountMode ? "Count Mode: ON" : "Count Mode: OFF") },
                            icon: { Image(systemName: isCountMode ? "checkmark.circle.fill" : "xmark.circle") }
                        )
                        .font(.headline)
                        .padding()
                        .background(Color.black.opacity(0.3))
                        .foregroundColor(.white)
                        .cornerRadius(15)
                    }
                }
                .padding(.horizontal)

                Spacer()

                // Display area for the flip result
                Text(isAnimating ? "Flipping..." : (result.isEmpty ? "Tap Coin to Flip" : result))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.5), radius: 5)
                    .frame(height: 60) // Prevents layout shifts during text changes

                // The 3D rotating coin view
                ZStack {
                    CoinSide(isHeads: true) // Front
                        .opacity(isFrontFacing ? 1.0 : 0.0)

                    CoinSide(isHeads: false) // Back
                        // The back view is scaled horizontally to counteract the mirror effect of the rotation.
                        .scaleEffect(x: -1, y: 1)
                        .opacity(isFrontFacing ? 0.0 : 1.0)
                }
                .frame(width: 220, height: 220)
                .rotation3DEffect(.degrees(rotation), axis: (x: 0, y: 1, z: 0))
                .onTapGesture(perform: flipCoin)

                Spacer()

                // MARK: - Count Mode UI
                if isCountMode {
                    VStack(spacing: 15) {
                        Text("Heads: \(headsCount) | Tails: \(tailsCount)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                        
                        // History view with circles as requested
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(flipHistory.enumerated()), id: \.offset) { _, isHeads in
                                    Circle()
                                        .fill(isHeads ? Color.yellow : Color(white: 0.8))
                                        .frame(width: 45, height: 45)
                                        .overlay(
                                            Text(isHeads ? "H" : "T")
                                                .font(.headline)
                                                .fontWeight(.bold)
                                                .foregroundColor(.black.opacity(0.8))
                                        )
                                        .shadow(radius: 3)
                                }
                            }
                            .padding(.horizontal)
                        }
                        .frame(height: 50)

                        // Slider for setting the history limit
                        VStack {
                            Slider(value: Binding(
                                get: { Double(maxRecords) },
                                set: { maxRecords = Int($0) }
                            ), in: 1...30, step: 1)
                            .accentColor(.yellow)
                            
                            Text("History Limit: \(maxRecords)")
                                .foregroundColor(.white.opacity(0.8))
                        }.padding(.horizontal, 40)
                    }
                    .padding(.vertical)
                    .background(Color.black.opacity(0.3))
                    .cornerRadius(20)
                    .padding(.horizontal)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
                
                Spacer()
            }
        }
        .animation(.default, value: isCountMode)
        .overlay(popupView) // Attaches the popup view over the main ZStack
    }

    // MARK: - Methods
    private func flipCoin() {
        guard !isAnimating else { return }
        isAnimating = true
        
        // This is where the magic happens!
        // Bool.random() returns `true` or `false` with a cryptographically secure 50/50 probability.
        // This is the correct and standard way to ensure a fair coin flip.
        let targetIsHeads = Bool.random()
        
        // Calculate rotation for a visually pleasing spin
        let randomSpins = 3 // Minimum full 360-degree spins for drama
        var totalDegrees = Double(randomSpins * 360)
        
        let isCurrentlyShowingHeads = round(rotation / 180).truncatingRemainder(dividingBy: 2) == 0
        
        if targetIsHeads != isCurrentlyShowingHeads {
            totalDegrees += 180 // Needs an extra half-flip to land on the correct side
        }

        // Use a spring animation for a more realistic feel
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            rotation += totalDegrees
        }

        // Update state after the animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            result = targetIsHeads ? "Heads!" : "Tails!"
            if isCountMode {
                flipHistory.insert(targetIsHeads, at: 0)
                // Trim the history if it exceeds the max limit
                if flipHistory.count > maxRecords {
                    flipHistory.removeLast()
                }
                // Show the summary popup when the limit is reached
                if flipHistory.count == maxRecords {
                    showPopup = true
                }
            }
            isAnimating = false
        }
    }

    // MARK: - Popup View
    @ViewBuilder
    private var popupView: some View {
        if showPopup {
            // Semi-transparent background dim
            Color.black.opacity(0.7)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture { showPopup = false } // Dismiss on tap

            VStack(spacing: 20) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 50))
                    .foregroundColor(.yellow)
                
                Text("History Limit Reached!")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Final Count:\nHeads: \(headsCount) | Tails: \(tailsCount)")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.bottom)

                Button("Clear & Restart") {
                    showPopup = false
                    flipHistory.removeAll()
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.yellow)
                .foregroundColor(.black)
                .cornerRadius(10)
                .fontWeight(.bold)
            }
            .padding(30)
            .background(Color(red: 0.2, green: 0.4, blue: 0.3).cornerRadius(20))
            .foregroundColor(.white)
            .shadow(radius: 20)
            .padding(40)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .animation(.spring(), value: showPopup)
        }
    }
}

// MARK: - Reusable CoinSide View
struct CoinSide: View {
    let isHeads: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: isHeads ? [.yellow, .orange] : [.gray, .white]),
                        center: .center, startRadius: 5, endRadius: 110
                    )
                )
                .shadow(color: .black.opacity(0.6), radius: 10, x: 0, y: 5)
            
            // Replaced the symbol with text as requested
            Text(isHeads ? "Heads" : "Tails")
                .font(.system(size: 48, weight: .heavy, design: .rounded))
                .foregroundColor(.black.opacity(0.6))

            // Adding a rim to the coin
            Circle()
                .strokeBorder(LinearGradient(gradient: Gradient(colors: [.white, .black]), startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 4)
                .opacity(0.7)
        }
    }
}

// MARK: - Preview
#Preview {
    ContentView()
}

