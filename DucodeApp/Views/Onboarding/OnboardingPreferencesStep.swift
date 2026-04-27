import SwiftUI

struct OnboardingPreferencesStep: View {
    @ObservedObject var state: OnboardingState
    @FocusState private var focusedField: Field?

    enum Field: Hashable { case allergies, dislikes, notes }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    OnboardingStepHeader(
                        title: "¿Qué tipo de comida prefieres?",
                        subtitle: "Selecciona tus estilos favoritos. Puedes elegir varios."
                    )

                    // Cuisines
                    VStack(alignment: .leading, spacing: 12) {
                        Text("ESTILO DE COCINA")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        FlowLayout(spacing: 8) {
                            ForEach(Cuisine.allCases) { cuisine in
                                SelectionChip(
                                    title: cuisine.rawValue,
                                    emoji: cuisine.emoji,
                                    isSelected: state.cuisines.contains(cuisine)
                                ) {
                                    toggleCuisine(cuisine)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Dietary
                    VStack(alignment: .leading, spacing: 12) {
                        Text("RESTRICCIONES")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        FlowLayout(spacing: 8) {
                            ForEach(DietaryRestriction.allCases) { restriction in
                                SelectionChip(
                                    title: restriction.rawValue,
                                    icon: restriction.icon,
                                    isSelected: state.dietary.contains(restriction)
                                ) {
                                    if state.dietary.contains(restriction) {
                                        state.dietary.remove(restriction)
                                    } else {
                                        state.dietary.insert(restriction)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Allergies
                    VStack(alignment: .leading, spacing: 8) {
                        Text("ALERGIAS")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        TextField("Ej: maní, mariscos, fresas...", text: $state.allergies, axis: .vertical)
                            .lineLimit(2)
                            .focused($focusedField, equals: .allergies)
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 24)
                    }

                    // Dislikes
                    VStack(alignment: .leading, spacing: 8) {
                        Text("NO ME GUSTA")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 24)

                        TextField("Ej: cilantro, hígado, brócoli...", text: $state.dislikes, axis: .vertical)
                            .lineLimit(2)
                            .focused($focusedField, equals: .dislikes)
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 24)
                    }

                    // Notas adicionales
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("CUÉNTAME MÁS (OPCIONAL)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        .padding(.horizontal, 24)

                        TextField("Ej: prefiero comidas rápidas en la noche, me gusta el picante…", text: $state.extraNotes, axis: .vertical)
                            .lineLimit(2...5)
                            .focused($focusedField, equals: .notes)
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .padding(.horizontal, 24)
                    }

                    Color.clear.frame(height: 16)
                }
                .padding(.top, 16)
            }
            .scrollDismissesKeyboard(.interactively)

            OnboardingPrimaryButton(title: "Siguiente") {
                focusedField = nil
                state.advance()
            }
        }
    }

    private func toggleCuisine(_ cuisine: Cuisine) {
        if cuisine == .sinPreferencia {
            state.cuisines = [.sinPreferencia]
            return
        }

        // Si seleccionas otra, quita "Sin preferencia"
        state.cuisines.remove(.sinPreferencia)

        if state.cuisines.contains(cuisine) {
            state.cuisines.remove(cuisine)
            if state.cuisines.isEmpty {
                state.cuisines = [.sinPreferencia]
            }
        } else {
            state.cuisines.insert(cuisine)
        }
    }
}

// MARK: - FlowLayout for chips

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let rows = computeRows(width: width, subviews: subviews)
        let height = rows.reduce(0) { partial, row in
            partial + row.height + (partial > 0 ? spacing : 0)
        }
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(width: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row.items {
                let size = subviews[item.index].sizeThatFits(.unspecified)
                subviews[item.index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private func computeRows(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentRow = Row()
        var x: CGFloat = 0

        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width && !currentRow.items.isEmpty {
                rows.append(currentRow)
                currentRow = Row()
                x = 0
            }
            currentRow.items.append(Item(index: index, size: size))
            currentRow.height = max(currentRow.height, size.height)
            x += size.width + spacing
        }

        if !currentRow.items.isEmpty {
            rows.append(currentRow)
        }
        return rows
    }

    private struct Row {
        var items: [Item] = []
        var height: CGFloat = 0
    }

    private struct Item {
        let index: Int
        let size: CGSize
    }
}
