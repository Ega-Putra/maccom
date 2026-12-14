import PDFKit
@main struct Test {
 static func main() throws {
 let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
 try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
 for photo in [false,true] {
 let url = dir.appendingPathComponent("Test-\(photo).pdf")
 var box = CGRect(x:0,y:0,width:500,height:500)
 let ctx = CGContext(url as CFURL, mediaBox:&box,nil)!
 ctx.beginPDFPage(nil)
 if photo {
 let bytes = Data((0..<12000000).map { _ in UInt8.random(in: 0...255) })
 let img = CGImage(width:2000,height:2000,bitsPerComponent:8,bitsPerPixel:24,bytesPerRow:6000,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:[],provider:CGDataProvider(data:bytes as CFData)!,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
 ctx.draw(img,in:box)
 }
 NSGraphicsContext.current = NSGraphicsContext(cgContext:ctx,flipped:false)
 ("Hello PDF" as NSString).draw(at:CGPoint(x:30,y:30),withAttributes:nil)
 NSGraphicsContext.current = nil
 ctx.endPDFPage()
 ctx.closePDF()
 let original = try Data(contentsOf:url)
 let r = try Compression.run(url)
 print(url.path,r.original,r.original-r.saved)
 let after = try Data(contentsOf:url)
 precondition(after == original)
 if photo {
 guard let out = r.output, PDFDocument(url:out)?.string?.contains("Hello PDF") == true else { fatalError() }
 let second = try Compression.run(url)
 precondition(second.output != out)
 }
 }
 }
}
