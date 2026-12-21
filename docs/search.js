"use strict";
const form=document.querySelector("form"), q=document.querySelector("#q"), count=document.querySelector("#count");
const topics=Array.from(document.querySelectorAll("nav li"), li => {
  const section=document.getElementById(li.firstElementChild.hash.slice(1));
  return {li, section, text:section.textContent.toLocaleLowerCase()};
});
form.hidden=false;
function refresh() {
  const terms=q.value.trim().toLocaleLowerCase().split(/\s+/).filter(Boolean);
  let matches=0;
  for (const {li,section,text} of topics) {
    const found=terms.every(term=>text.includes(term));
    li.hidden=section.hidden=!found;
    if(found) matches++;
  }
  count.textContent=terms.length ? (matches ? matches+" matching topic"+(matches===1?"":"s") : "No topics found. Try a shorter search.") : "";
}
q.addEventListener("input",refresh);
q.addEventListener("keydown",event=>{if(event.key==="Escape"){q.value="";refresh();}});
form.addEventListener("submit",event=>{event.preventDefault();document.querySelector("nav li:not([hidden]) a")?.click();});
window.addEventListener("hashchange",()=>{const dest=document.getElementById(location.hash.slice(1));if(dest?.hidden){q.value="";refresh();dest.scrollIntoView();}});
