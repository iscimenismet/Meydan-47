/// <reference types="vite/client" />
declare module '*.css';
declare module '*?inline' { const u: string; export default u; }
