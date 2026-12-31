(() => {
  const form=document.getElementById("loginForm");
  if(!form)return;
  const message=document.getElementById("loginMessage");
  const submit=form.querySelector('button[type="submit"]');
  function show(text,isError){message.textContent=text;message.className="login-message "+(isError?"error":"success")}
  window.addEventListener("evomac-supabase-ready",()=>{
    window.evomacClientReady=true;
  });
  form.addEventListener("submit",async(event)=>{
    event.preventDefault();
    const client=window.evomacSupabase;
    if(!client){show("Koneksi belum siap. Muat ulang halaman dan coba lagi.",true);return}
    submit.disabled=true;submit.textContent="Memeriksa akun...";
    const email=document.getElementById("email").value.trim();
    const password=document.getElementById("password").value;
    const {data,error}=await client.auth.signInWithPassword({email,password});
    if(error){show("Login gagal. Periksa email dan kata sandi, lalu coba kembali.",true);submit.disabled=false;submit.textContent="Masuk ke Dashboard";return}
    const {data:profile,error:profileError}=await client.from("profiles").select("role,full_name").eq("id",data.user.id).single();
    if(profileError||!profile){await client.auth.signOut();show("Profil akun belum tersedia. Hubungi Admin EVOMAC.",true);submit.disabled=false;submit.textContent="Masuk ke Dashboard";return}
    window.location.href="./index.html";
  });
})();