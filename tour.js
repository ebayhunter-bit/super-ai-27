/**
 * eBay Titan AI — tour.js
 * First-login guided tour. Centered modal, 4 steps, shown once.
 * Marks users/{uid}.tourCompleted = true via titanAuth.saveProfile-style write.
 * Visual only — does not touch auth, scanner, or subscription logic.
 */
"use strict";
(function(){
  var STEPS = [
    { icon:"🏠", title:"Dashboard Overview", body:"This is your command center. Track your plan, daily scans, workspace, and account — all in one place." },
    { icon:"🔬", title:"AI Product Scanner", body:"Scan any eBay keyword and Titan AI returns demand, VERO safety, and opportunity scores. Free accounts get 3 scans per day." },
    { icon:"🛡️", title:"VERO Protection", body:"Every result is checked against 450+ trademarked brands, so you avoid risky listings and keep your account safe." },
    { icon:"🚀", title:"Upgrade Anytime", body:"Unlock unlimited scans, full profit analysis, competition intelligence, and Telegram winner alerts whenever you're ready." }
  ];
  var idx = 0, uidForSave = null, overlay = null;

  function markComplete(){
    if(!uidForSave) return;
    try {
      if(window.titanAuth && window.titanAuth.saveProfileTour){
        window.titanAuth.saveProfileTour(uidForSave);
      } else if(window.firebase && firebase.firestore){
        firebase.firestore().collection("users").doc(uidForSave).set(
          { tourCompleted:true, updatedAt: firebase.firestore.FieldValue.serverTimestamp() },
          { merge:true }
        ).catch(function(e){ console.warn("[tour] save failed:", e && e.code); });
      }
    } catch(e){ console.warn("[tour] save error:", e); }
  }

  function close(done){
    if(overlay){ overlay.classList.remove("show"); setTimeout(function(){ if(overlay) overlay.remove(); overlay=null; }, 250); }
    if(done) markComplete(); else markComplete(); // either way, never show again
  }

  function render(){
    var s = STEPS[idx];
    overlay.innerHTML =
      '<div class="ttour-card">'
      + '<div class="ttour-dots">' + STEPS.map(function(_,i){ return '<span class="ttour-dot'+(i===idx?" active":"")+'"></span>'; }).join("") + '</div>'
      + '<div class="ttour-icon">'+s.icon+'</div>'
      + '<h3 class="ttour-title">'+s.title+'</h3>'
      + '<p class="ttour-body">'+s.body+'</p>'
      + '<div class="ttour-actions">'
      +   '<button class="ttour-skip" id="ttourSkip">Skip</button>'
      +   '<button class="ttour-next btn-glow" id="ttourNext">'+(idx===STEPS.length-1?"Get Started →":"Next →")+'</button>'
      + '</div>'
      + '</div>';
    document.getElementById("ttourSkip").addEventListener("click", function(){ close(false); });
    document.getElementById("ttourNext").addEventListener("click", function(){
      if(idx < STEPS.length-1){ idx++; render(); } else { close(true); }
    });
  }

  function start(uid){
    uidForSave = uid || null;
    if(document.getElementById("ttourOverlay")) return; // already open
    overlay = document.createElement("div");
    overlay.id = "ttourOverlay";
    overlay.className = "ttour-overlay";
    document.body.appendChild(overlay);
    idx = 0;
    render();
    requestAnimationFrame(function(){ overlay.classList.add("show"); });
  }

  window.startTitanTour = start;
})();
