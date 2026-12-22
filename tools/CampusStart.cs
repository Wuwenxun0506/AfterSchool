using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
class CampusStart {
 [DllImport("user32.dll")] static extern bool ShowWindowAsync(IntPtr h,int n);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int w,int d,int flags);
 struct RECT {public int x,y,r,b;}
 static void Main() {
  SetProcessDPIAware();
  using(var gate=new Mutex(false,@"Local\AfterSchoolDesktop516")){
   if(!gate.WaitOne(3000))return;
   try {
    var dir=AppDomain.CurrentDomain.BaseDirectory;
    var path=Path.Combine(dir,"AfterSchool.exe");
    foreach(var p in Process.GetProcessesByName("AfterSchool")){
     try{
      if(!String.Equals(p.MainModule.FileName,path,StringComparison.OrdinalIgnoreCase))continue;
      for(int k=0;k<80 && p.MainWindowHandle==IntPtr.Zero;k++){Thread.Sleep(100);p.Refresh();}
      var h=p.MainWindowHandle;
      if(h==IntPtr.Zero)return;
      if(IsIconic(h))ShowWindowAsync(h,9);
      for(int k=0;k<40 && IsIconic(h);k++)Thread.Sleep(50);
      RECT r;
      if(!IsIconic(h) && GetWindowRect(h,out r)){
       bool visible=false;
       foreach(var s in Screen.AllScreens){
        var a=s.WorkingArea;
        if(r.x<a.Right-64 && r.r>a.Left+64 && r.y>=a.Top-16 && r.y<a.Bottom-32)visible=true;
       }
       if(!visible){
        var a=Screen.PrimaryScreen.WorkingArea;
        int w=Math.Min(1296,a.Width),d=Math.Min(760,a.Height);
        SetWindowPos(h,IntPtr.Zero,a.Left+(a.Width-w)/2,a.Top+(a.Height-d)/2,w,d,0x40);
       }
      }
      SetForegroundWindow(h);
      return;
     }catch(InvalidOperationException){}catch(System.ComponentModel.Win32Exception){}
    }
    Process.Start(new ProcessStartInfo(path,"--windowed --resolution 1280x720"){WorkingDirectory=dir});
   }finally{gate.ReleaseMutex();}
  }
 }
}
