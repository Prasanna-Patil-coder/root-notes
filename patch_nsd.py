import os
import re

cpp_path = 'third_party/nsd_windows/windows/nsd_windows.cpp'
h_path = 'third_party/nsd_windows/windows/nsd_windows.h'
plugin_cpp_path = 'third_party/nsd_windows/windows/nsd_windows_plugin.cpp'
plugin_h_path = 'third_party/nsd_windows/windows/nsd_windows_plugin.h'

# Patch nsd_windows.h
h_code = open(h_path, 'r').read()
h_code = h_code.replace(
    'NsdWindows(std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel);',
    'NsdWindows(flutter::PluginRegistrarWindows* registrar);'
)
h_code = h_code.replace(
    'std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel;',
    'std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel;\n\t\tflutter::PluginRegistrarWindows* registrar;\n\t\tLONG_PTR callbackPtr;\n\t\tvoid RunOnMainThread(std::function<void()> func);'
)
open(h_path, 'w').write(h_code)

# Patch nsd_windows_plugin.h
plugin_h_code = open(plugin_h_path, 'r').read()
plugin_h_code = plugin_h_code.replace(
    'NsdWindowsPlugin(std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel);',
    'NsdWindowsPlugin(flutter::PluginRegistrarWindows* registrar);'
)
open(plugin_h_path, 'w').write(plugin_h_code)

# Patch nsd_windows_plugin.cpp
plugin_cpp_code = open(plugin_cpp_path, 'r').read()
plugin_cpp_code = plugin_cpp_code.replace(
    'auto nsdWindows = std::make_unique<NsdWindowsPlugin>(std::move(methodChannel));',
    'auto nsdWindows = std::make_unique<NsdWindowsPlugin>(registrar);'
)
plugin_cpp_code = plugin_cpp_code.replace(
    'NsdWindowsPlugin::NsdWindowsPlugin(std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel) : nsdWindows(std::move(methodChannel)) {}',
    'NsdWindowsPlugin::NsdWindowsPlugin(flutter::PluginRegistrarWindows* registrar) : nsdWindows(registrar) {}'
)
open(plugin_cpp_path, 'w').write(plugin_cpp_code)

# Patch nsd_windows.cpp
cpp_code = open(cpp_path, 'r').read()

cpp_code = cpp_code.replace(
    '#include <flutter/plugin_registrar_windows.h>',
    '#include <flutter/plugin_registrar_windows.h>\n#include <functional>'
)

# Re-write the constructor
cpp_code = cpp_code.replace(
    'NsdWindows::NsdWindows(std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> methodChannel) {',
    '''NsdWindows::NsdWindows(flutter::PluginRegistrarWindows* registrar) {
\tthis->registrar = registrar;
\tauto methodChannel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
\tregistrar->messenger(), "com.haberey/nsd", &flutter::StandardMethodCodec::GetInstance());'''
)

# Re-write destructor
cpp_code = cpp_code.replace(
    'NsdWindows::~NsdWindows() {}',
    '''NsdWindows::~NsdWindows() {
\tif (callbackPtr) {
\t\tregistrar->UnregisterTopLevelWindowProcDelegate(static_cast<int>(callbackPtr));
\t}
}
void NsdWindows::RunOnMainThread(std::function<void()> func) {
\tauto* task = new std::function<void()>(std::move(func));
\tHWND hwnd = registrar->GetView()->GetNativeWindow();
\tPostMessage(hwnd, WM_APP + 4821, reinterpret_cast<WPARAM>(task), 0);
}'''
)

# Hook the Windows Proc in constructor
cpp_code = cpp_code.replace(
    'this->systemRequirementsSatisfied = CheckSystemRequirementsSatisfied();',
    '''this->systemRequirementsSatisfied = CheckSystemRequirementsSatisfied();
\tcallbackPtr = registrar->RegisterTopLevelWindowProcDelegate(
\t\t[](HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) -> std::optional<LRESULT> {
\t\t\tif (message == WM_APP + 4821) {
\t\t\t\tauto* task = reinterpret_cast<std::function<void()>*>(wparam);
\t\t\t\t(*task)();
\t\t\t\tdelete task;
\t\t\t\treturn 0;
\t\t\t}
\t\t\treturn std::nullopt;
\t\t});'''
)

# Wrap InvokeMethod calls
cpp_code = re.sub(r'(methodChannel->InvokeMethod\([^;]+;)', r'RunOnMainThread([this, handle]() { \1 });', cpp_code)

open(cpp_path, 'w').write(cpp_code)
print("NSD Patched")
