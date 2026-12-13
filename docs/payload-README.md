Slexion FullWinRT - 离线运行库载荷
==================================

本目录包含 33 个 Microsoft 官方可再发行运行库安装包（.NET、VC++、DirectX 等），
供 FullWinRT 在无网络环境下离线安装使用。


使用方法
--------
1. 下载 FullWinRT.exe（约 26 MB）。
2. 把本目录整体放到 FullWinRT.exe 所在的文件夹里，使最终路径形如：

       <FullWinRT.exe 所在目录>\payload\
           ├─ dotnet8-desktop-x64.exe
           ├─ vc_redist.x64.exe
           └─ ...

   注意：目录名必须是 payload，且与 FullWinRT.exe 同级，不要嵌套多一层。
3. 双击 FullWinRT.exe。
4. 界面日志区会显示一行：

       离线载荷: <路径>（命中则不再联网下载）

   - 显示这一行 = 已识别成功，接下来全程不联网。
   - 显示「未找到 payload 目录，将联网下载」= 目录放错了位置，请按第 2 步检查。
5. 勾选需要的运行库，点「开始下载并安装」。
   payload 里有的会被直接复制并安装，缺失的才会联网下载。


文件校验
--------
    sha256sum -c SHA256SUMS.txt

Windows 下可用：

    certutil -hashfile <文件名> SHA256


来源说明
--------
全部文件均来自 Microsoft 官方分发渠道，保留原始文件名与出处，
未做任何修改或重新打包。若某项安装包 Microsoft 已下架，
本目录内对应文件即为该版本的最后一版归档。
