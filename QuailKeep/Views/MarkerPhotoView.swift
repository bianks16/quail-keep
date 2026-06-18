//
//  MarkerPhotoView.swift
//  QuailKeep
//
//  Photos of coveys / eggs / cages with captions, stored on disk.
//

import SwiftUI

struct MarkerPhotoView: View {
    @EnvironmentObject var store: QuailStore
    @State private var showPicker = false
    @State private var pickedImage: UIImage?
    @State private var caption = ""
    @State private var coveyTag: UUID?

    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            QK.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    addCard
                    if store.photos.isEmpty {
                        QKCard { QKEmptyState(icon: "photo.on.rectangle", title: "No photos",
                                              message: "Add a photo of a covey, eggs or a cage.") }
                    } else {
                        LazyVGrid(columns: cols, spacing: 12) {
                            ForEach(store.photos) { photo in
                                photoCell(photo)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 96)
            }
        }
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) {
            PhotoPicker { img in pickedImage = img }
        }
    }

    private var addCard: some View {
        QKCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Add photo").font(.system(size: 14, weight: .bold)).foregroundColor(QK.textMain)
                if let img = pickedImage {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 150).frame(maxWidth: .infinity).clipped().cornerRadius(12)
                }
                QKButton(title: pickedImage == nil ? "Choose Photo" : "Choose Another",
                         icon: "photo.badge.plus", kind: .secondary) { showPicker = true }
                if pickedImage != nil {
                    TextField("Caption", text: $caption)
                        .padding(12).background(QK.bgSecondary).cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
                    if !store.coveys.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                QKChip(title: "General", selected: coveyTag == nil) { coveyTag = nil }
                                ForEach(store.coveys) { c in
                                    QKChip(title: c.name, selected: coveyTag == c.id) { coveyTag = c.id }
                                }
                            }
                        }
                    }
                    QKButton(title: "Save Photo", icon: "checkmark") { savePhoto() }
                }
            }
        }
        .qkAppear()
    }

    private func photoCell(_ photo: PhotoNote) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                if let img = ImageStore.load(photo.fileName) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 130).frame(maxWidth: .infinity).clipped().cornerRadius(12)
                } else {
                    RoundedRectangle(cornerRadius: 12).fill(QK.bgSecondary).frame(height: 130)
                        .overlay(Image(systemName: "photo").foregroundColor(QK.textMuted))
                }
                Button { store.deletePhoto(photo) } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.white)
                        .background(Circle().fill(QK.danger)).font(.system(size: 18))
                }.padding(6).buttonStyle(QKPressStyle())
            }
            if !photo.caption.isEmpty {
                Text(photo.caption).font(.system(size: 12, weight: .medium)).foregroundColor(QK.textMain).lineLimit(2)
            }
            if let id = photo.coveyID, let c = store.coveys.first(where: { $0.id == id }) {
                QKStatusPill(text: c.name, color: QK.primary)
            }
        }
        .padding(8).background(QK.card).cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(QK.border, lineWidth: 1))
    }

    private func savePhoto() {
        guard let img = pickedImage, let name = ImageStore.save(img) else { return }
        store.addPhoto(PhotoNote(coveyID: coveyTag, fileName: name, caption: caption))
        pickedImage = nil; caption = ""; coveyTag = nil
    }
}
