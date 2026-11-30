import { createContext, useContext } from 'react';
import type { Analysis, Company, Locale, Session } from './types';
import type { Word } from './i18n';
export interface AtlasContextValue {
  locale:Locale;session:Session;companies:Company[];analyses:Record<string,Analysis|null>;analysisErrors:Record<string,string>;
  loading:boolean;busy:boolean;t:(key:Word)=>string;copy:(fr:string,en:string,ar:string)=>string;
  companyUrl:(id:string,module?:string)=>string;perform:(operation:()=>Promise<unknown>,success?:string)=>Promise<boolean>;
  refresh:()=>Promise<void>;notify:(message:string)=>void;
  feedback:{message:string;error?:boolean}|null;dismissFeedback:()=>void;
}
export const AtlasContext=createContext<AtlasContextValue|null>(null);
export function useAtlas(){const value=useContext(AtlasContext);if(!value)throw new Error('Atlas context missing');return value;}
