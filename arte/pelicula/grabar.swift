// grabar pid segundos salida.mov: graba solo la ventana mayor de ese proceso, a 60 fps y resolución nativa.
import ScreenCaptureKit; import AVFoundation; import AppKit
final class G: NSObject, SCStreamOutput {
  let w: AVAssetWriter, i: AVAssetWriterInput; var t0: CMTime?; var n=0
  init(_ u: URL,_ a:Int,_ b:Int) throws { w = try AVAssetWriter(outputURL:u,fileType:.mov); i = AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.proRes422,AVVideoWidthKey:a,AVVideoHeightKey:b]); i.expectsMediaDataInRealTime=true; w.add(i); w.startWriting() }
  func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of t: SCStreamOutputType) {
    guard t == .screen, b.isValid, let at = CMSampleBufferGetSampleAttachmentsArray(b,createIfNecessary:false) as? [[SCStreamFrameInfo:Any]], let r = at.first?[.status] as? Int, r == SCFrameStatus.complete.rawValue else { return }
    let p = b.presentationTimeStamp; if t0 == nil { t0 = p; w.startSession(atSourceTime:p) }; if i.isReadyForMoreMediaData { i.append(b); n+=1 } }
}
let _ = NSApplication.shared
Task { do {
  let pid = pid_t(CommandLine.arguments[1])!, seg = Double(CommandLine.arguments[2])!, u = URL(fileURLWithPath:CommandLine.arguments[3]); try? FileManager.default.removeItem(at:u)
  let c = try await SCShareableContent.excludingDesktopWindows(true,onScreenWindowsOnly:true)
  guard let v = c.windows.filter({$0.owningApplication?.processID==pid}).max(by:{$0.frame.width*$0.frame.height < $1.frame.width*$1.frame.height}) else { print("sin ventana"); exit(1) }
  let k = SCStreamConfiguration(); k.width=Int(v.frame.width)*2; k.height=Int(v.frame.height)*2; k.minimumFrameInterval=CMTime(value:1,timescale:60); k.showsCursor=false; k.ignoreShadowsSingleWindow=true; k.includeChildWindows=true; k.queueDepth=8; k.pixelFormat=kCVPixelFormatType_32BGRA; k.backgroundColor = .clear
  let g = try G(u,k.width,k.height); let s = SCStream(filter:SCContentFilter(desktopIndependentWindow:v),configuration:k,delegate:nil)
  try s.addStreamOutput(g,type:.screen,sampleHandlerQueue:DispatchQueue(label:"g")); try await s.startCapture(); try await Task.sleep(nanoseconds:UInt64(seg*1e9)); try await s.stopCapture(); g.i.markAsFinished(); await g.w.finishWriting(); print("\(g.n) fotogramas \(k.width)x\(k.height)"); exit(0)
 } catch { print("error \(error)"); exit(2) } }
RunLoop.main.run()
