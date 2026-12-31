(() => {
  function init(){
    const client=window.evomacSupabase;
    if(!client)return;
    client.auth.getSession().then(async({data,error})=>{
      if(error||!data.session){window.location.replace("./login.html");return}
      const {data:profile,error:profileError}=await client.from("profiles").select("role,full_name").eq("id",data.session.user.id).single();
      if(profileError||!profile){await client.auth.signOut();window.location.replace("./login.html");return}
      const role=profile.role;
      document.body.dataset.role=role;
      const label=document.getElementById("accountLabel");
      if(label)label.textContent=(profile.full_name||data.session.user.email)+" · "+role.toUpperCase();
      document.querySelectorAll(".admin-only").forEach(el=>el.hidden=role!=="admin");
      const title=document.getElementById("roleTitle");
      const desc=document.getElementById("roleDescription");
      if(title)title.textContent=role==="admin"?"Admin EVOMAC":role==="coach"?"Pelatih EVOMAC":"Orang Tua Atlet";
      if(desc)desc.textContent=role==="admin"?"Akses administrasi klub.":role==="coach"?"Akses pembinaan atlet yang ditugaskan.":"Akses laporan atlet yang terhubung dengan akun ini.";
      const welcome=document.getElementById("welcomeText");
      if(welcome)welcome.textContent=role==="admin"?"Kelola aktivitas klub dan perkembangan atlet.":role==="coach"?"Kelola latihan, absensi, dan penilaian atlet binaan.":"Pantau perkembangan latihan putra-putri Anda.";
      const logout=document.getElementById("logoutButton");
      if(logout)logout.addEventListener("click",async()=>{await client.auth.signOut();window.location.replace("./login.html")});
    });
  }
  if(window.evomacSupabase) init();
  else window.addEventListener("evomac-supabase-ready",init,{once:true});
})();