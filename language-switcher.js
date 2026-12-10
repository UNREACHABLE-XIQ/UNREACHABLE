(function(){
  if (document.getElementById('xiq-language-switcher')) return;
  var box=document.createElement('div');
  box.id='xiq-language-switcher';
  box.setAttribute('aria-label','Choose website language');
  box.innerHTML='<span class="xiq-language-label">🌐 Language</span><div id="google_translate_element"></div>';
  var style=document.createElement('style');
  style.textContent='#xiq-language-switcher{position:fixed;z-index:99999;top:10px;right:12px;display:flex;align-items:center;gap:7px;padding:7px 10px;background:rgba(7,15,28,.96);border:1px solid #35516d;border-radius:10px;box-shadow:0 5px 22px rgba(0,0,0,.35);color:#edf5ff;font:12px/1.3 system-ui,sans-serif;direction:ltr}#xiq-language-switcher .xiq-language-label{white-space:nowrap;color:#8be9fd;font-weight:700}#xiq-language-switcher .goog-te-gadget{font:12px system-ui,sans-serif!important;color:#edf5ff!important}#xiq-language-switcher .goog-te-gadget-simple{background:#10243a!important;border:1px solid #496784!important;border-radius:7px;padding:4px!important}#xiq-language-switcher .goog-te-gadget-simple span{color:#edf5ff!important}#xiq-language-switcher img{display:none!important}body{padding-top:48px!important}@media(max-width:560px){#xiq-language-switcher{top:6px;right:6px;padding:5px 7px;gap:4px}body{padding-top:52px!important}}';
  document.head.appendChild(style);document.body.appendChild(box);
  window.googleTranslateElementInit=function(){
    new google.translate.TranslateElement({pageLanguage:document.documentElement.lang||'en',includedLanguages:'en,fa,ar,zh-CN,ru,es,fr,de',autoDisplay:false,layout:google.translate.TranslateElement.InlineLayout.SIMPLE},'google_translate_element');
  };
  var s=document.createElement('script');s.src='https://translate.google.com/translate_a/element.js?cb=googleTranslateElementInit';s.async=true;document.head.appendChild(s);
})();