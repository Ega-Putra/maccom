import Foundation

struct PDFMenu: Codable {
    static let advancedKey = "advancedCompression"
    static let choices = ["Low", "Medium", "High"]
    let choice: String?
    let files: [URL]
    var target: String?
}

enum Documents {
    static let groups = [
        "word": ["docx", "docm", "dotx", "dotm"],
        "xl": ["xlsx", "xlsm", "xltx", "xltm", "xlsb"],
        "ppt": ["pptx", "pptm", "potx", "potm", "ppsx", "ppsm"]
    ]
    static let images = "jpg jpeg jpe jfif jxl svg png apng gif webp heic heif avif tif tiff bmp dib jp2 j2k jpf tga ico icns psd psb ppm pgm pbm pnm pam qoi hdr dng cr2 cr3 nef nrw arw srf sr2 raf rw2 orf pef srw raw".components(separatedBy: " ")
    static let videos = "mp4 mov m4v mkv webm avi wmv asf mpg mpeg mpe m2v m2p vob ts m2ts mts m2t 3gp 3gpp 3g2 flv f4v ogv ogm divx mxf dv rm rmvb mod tod h264 h265 hevc av1 ivf m4s".components(separatedBy: " ")
    static let audio = [
        "mp3", "mp2", "mp1", "mpa", "m4a", "m4b", "m4r", "aac", "adts", "alac",
        "wav", "wave", "bwf", "w64", "rf64", "aif", "aiff", "aifc", "caf", "au", "snd",
        "flac", "ogg", "oga", "opus", "spx", "weba", "mka", "wma", "ape", "wv", "tta",
        "mpc", "mpp", "tak", "shn", "dsf", "dff", "amr", "awb", "3ga", "ac3", "eac3",
        "dts", "dtshd", "truehd", "thd", "mlp", "ra", "voc", "gsm",
        "ast", "oma", "aa3", "sph", "nist", "qcp", "rso", "sbc", "loas", "latm"
    ]
    static let formats = images + videos + audio + ["pdf"] + groups.values.flatMap { $0 }
    static let imageTargets = ["jpg", "jpeg", "png", "webp", "heic", "avif", "gif", "tiff", "bmp", "jp2", "qoi", "ico", "pdf"]
    static let videoTargets = ["mp4", "mov", "m4v", "mkv", "webm", "avi", "gif", "webp", "mp3", "m4a", "aac", "wav", "flac"]
    static let audioTargets = ["mp3", "m4a", "aac", "wav", "flac", "aiff", "ogg", "opus", "caf", "wma"]
    static let pdfTargets = ["png", "jpg", "jpeg", "webp", "heic", "tiff"]
    static let allTargets: [String] = {
        var seen = Set<String>()
        return (imageTargets + videoTargets + audioTargets + pdfTargets).filter { seen.insert($0).inserted }
    }()

    static func targets(for files: [URL]) -> [String] {
        guard !files.isEmpty, files.allSatisfy(supports) else { return [] }
        let types = Set(files.map { $0.pathExtension.lowercased() })
        for (inputs, outputs) in [(images, imageTargets), (videos, videoTargets), (audio, audioTargets), (["pdf"], pdfTargets)] {
            if types.isSubset(of: inputs) { return outputs.filter { !types.contains($0) } }
        }
        return []
    }

    static func supports(_ file: URL) -> Bool {
        file.isFileURL && !file.hasDirectoryPath && !file.lastPathComponent.hasPrefix("~$")
            && formats.contains(file.pathExtension.lowercased())
    }
    static func title(_ files: [URL]) -> String {
        let types = Set(files.map { $0.pathExtension.uppercased() })
        if types.count == 1, let ext = types.first { return String(format: L("Compress %@"), ext) }
        if files.allSatisfy({ images.contains($0.pathExtension.lowercased()) }) { return L("Compress Images") }
        if files.allSatisfy({ videos.contains($0.pathExtension.lowercased()) }) { return L("Compress Videos") }
        if files.allSatisfy({ audio.contains($0.pathExtension.lowercased()) }) { return L("Compress Audio") }
        return L("Compress Files")
    }
}

func L(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: key, table: nil)
}
