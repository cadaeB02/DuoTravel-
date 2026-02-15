import SwiftUI

struct GlobalBudgetView: View {
    @ObservedObject var store: TripStore
    
    var totalSpent: Double {
        store.trips.reduce(0) { $0 + $1.budgetSpent }
    }
    
    var totalBudget: Double {
        store.trips.reduce(0) { $0 + $1.budgetTotal }
    }
    
    var allExpenses: [(trip: Trip, expense: Expense)] {
        var result: [(trip: Trip, expense: Expense)] = []
        for trip in store.trips {
            for expense in trip.expenses {
                result.append((trip: trip, expense: expense))
            }
        }
        return result.sorted { $0.expense.date > $1.expense.date }
    }
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            ScrollView {
                VStack(spacing: 20) {
                    Text("Global Budget")
                        .font(.largeTitle).bold().foregroundColor(.white)
                        .padding(.top, 20)
                    
                    // Big Total Card
                    GlassBox(height: 180) {
                        VStack(spacing: 12) {
                            Text("TOTAL SPENT")
                                .font(.caption).bold().foregroundColor(.gray)
                            
                            Text("$\(Int(totalSpent))")
                                .font(.system(size: 56, weight: .bold))
                                .foregroundColor(.white)
                            
                            // Progress Bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.white.opacity(0.2))
                                        .frame(height: 8)
                                    
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(totalSpent < totalBudget ? Color.green : Color.red)
                                        .frame(width: min(geo.size.width * CGFloat(totalSpent / max(totalBudget, 1)), geo.size.width), height: 8)
                                }
                            }
                            .frame(height: 8)
                            
                            Text("of $\(Int(totalBudget)) across all trips")
                                .font(.caption).foregroundColor(.gray)
                        }
                    }
                    
                    // Trip Breakdown
                    VStack(alignment: .leading, spacing: 12) {
                        Text("By Trip")
                            .font(.headline)
                            .foregroundColor(.gray)
                        
                        ForEach(store.trips.filter { $0.budgetSpent > 0 }) { trip in
                            GlassBox(height: 60) {
                                HStack {
                                    Image(systemName: trip.coverImageName)
                                        .foregroundColor(.white)
                                    
                                    Text(trip.destination)
                                        .foregroundColor(.white)
                                    
                                    Spacer()
                                    
                                    Text("$\(Int(trip.budgetSpent))")
                                        .font(.headline).bold()
                                        .foregroundColor(.white)
                                }
                            }
                        }
                    }
                    
                    // Recent Activity
                    if !allExpenses.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent Activity")
                                .font(.headline)
                                .foregroundColor(.gray)
                            
                            ForEach(allExpenses.prefix(10), id: \.expense.id) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.expense.title)
                                            .font(.subheadline)
                                            .foregroundColor(.white)
                                        
                                        Text("\(item.expense.category) • \(item.trip.destination)")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Text("-$\(Int(item.expense.amount))")
                                        .font(.subheadline).bold()
                                        .foregroundColor(.red.opacity(0.8))
                                }
                                .padding(.vertical, 8)
                            }
                        }
                    }
                    
                    Spacer(minLength: 50)
                }
                .padding()
            }
        }
    }
}
