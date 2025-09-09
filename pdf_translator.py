#!/usr/bin/env python3
"""
Traducteur PDF avec API Claude
Utilise l'API Claude d'Anthropic pour des traductions de haute qualité
"""

import re
import fitz  # PyMuPDF
import anthropic
import argparse
import os
from typing import List, Dict, Tuple
import logging
import time

# Configuration du logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

class ClaudePDFTranslator:
    def __init__(self, api_key: str, source_lang='auto', target_lang='en'):
        """
        Initialise le traducteur PDF avec Claude

        Args:
            api_key (str): Clé API Claude
            source_lang (str): Langue source
            target_lang (str): Langue cible
        """
        self.client = anthropic.Anthropic(api_key=api_key)
        self.source_lang = source_lang
        self.target_lang = target_lang

        # Mapping des codes de langues
        self.lang_names = {
            'en': 'anglais',
            'fr': 'français',
            'es': 'espagnol',
            'de': 'allemand',
            'it': 'italien',
            'pt': 'portugais',
            'ru': 'russe',
            'zh': 'chinois',
            'ja': 'japonais',
            'ko': 'coréen',
            'ar': 'arabe',
            'hi': 'hindi',
            'auto': 'auto-détection'
        }

    def get_language_name(self, code: str) -> str:
        """Convertit un code langue en nom"""
        return self.lang_names.get(code, code)

    def is_code_block(self, text: str) -> bool:
        """Détecte si un paragraphe contient du code"""
        code_indicators = [
            r'@Override\s+public',
            r'if\s*\([^)]+\)\s*{?',
            r'return\s+(true|false|null)',
            r'instanceof\s+\w+',
            r'\w+\s*=\s*\([^)]+\)',
            r'public\s+(class|interface|enum)',
            r'private\s+(static\s+)?final',
            r'{\s*$',
            r'}\s*$',
        ]

        for pattern in code_indicators:
            if re.search(pattern, text, re.MULTILINE):
                return True
        return False

    def translate_with_claude(self, text: str, context: str = "") -> str:
        """
        Traduit un texte avec l'API Claude

        Args:
            text (str): Texte à traduire
            context (str): Contexte additionnel

        Returns:
            str: Texte traduit
        """
        if not text.strip():
            return text

        # Ne pas traduire les blocs de code
        if self.is_code_block(text):
            logger.info(f"Bloc de code préservé: {text[:50]}...")
            return text

        # Ne pas traduire les lignes très courtes non-textuelles
        if len(text.strip()) < 15 and re.search(r'^[^a-zA-Z]*$', text.strip()):
            return text

        try:
            source_name = self.get_language_name(self.source_lang)
            target_name = self.get_language_name(self.target_lang)

            # Construire le prompt pour Claude
            if self.source_lang == 'auto':
                prompt = f"""Traduis ce texte vers le {target_name}. 

                        INSTRUCTIONS IMPORTANTES:
                        - Préserve EXACTEMENT tous les termes techniques : noms de classes Java, méthodes, annotations (@Override, etc.)
                        - Préserve les noms propres, URLs, emails
                        - Préserve la structure et mise en forme du texte
                        - Traduis seulement le contenu narratif et explicatif
                        - Si c'est du code informatique, ne traduis PAS du tout
                        
                        {context}
                        
                        Texte à traduire:
                        {text}
                        
                        Traduction:"""
            else:
                prompt = f"""Traduis ce texte du {source_name} vers le {target_name}.

                            INSTRUCTIONS IMPORTANTES:
                            - Préserve EXACTEMENT tous les termes techniques : noms de classes Java, méthodes, annotations (@Override, etc.)
                            - Préserve les noms propres, URLs, emails  
                            - Préserve la structure et mise en forme du texte
                            - Traduis seulement le contenu narratif et explicatif
                            - Si c'est du code informatique, ne traduis PAS du tout
                            
                            {context}
                            
                            Texte à traduire:
                            {text}
                            
                            Traduction:"""

            # Appel à l'API Claude
            response = self.client.messages.create(
                model="claude-3-5-sonnet-20241022",
                max_tokens=4000,
                temperature=0.3,  # Plus créatif pour les traductions
                messages=[
                    {
                        "role": "user",
                        "content": prompt
                    }
                ]
            )

            translation = response.content[0].text.strip()

            # Petite pause pour respecter les limites de taux
            time.sleep(0.1)

            return translation

        except Exception as e:
            logger.error(f"Erreur lors de la traduction Claude: {e}")
            return text  # Retourner le texte original en cas d'erreur

    def clean_text_for_pdf(self, text: str) -> str:
        """Nettoie le texte pour ReportLab"""
        if not text:
            return ""

        # Échapper les caractères XML/HTML
        text = text.replace('&', '&amp;')
        text = text.replace('<', '&lt;')
        text = text.replace('>', '&gt;')
        text = text.replace('"', '&quot;')
        text = text.replace("'", '&#39;')

        # Nettoyer les caractères de contrôle
        text = re.sub(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', '', text)

        # Préserver les retours à la ligne pour le code
        if not self.is_code_block(text):
            text = re.sub(r'\n(?!\n)', ' ', text)

        return text.strip()

    def create_pdf_from_text(self, text_content: str, output_path: str) -> bool:
        """Crée un PDF avec mise en forme"""
        try:
            from reportlab.lib.pagesizes import A4
            from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Preformatted
            from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle

            doc = SimpleDocTemplate(
                output_path,
                pagesize=A4,
                rightMargin=72,
                leftMargin=72,
                topMargin=72,
                bottomMargin=18
            )

            styles = getSampleStyleSheet()

            style_normal = ParagraphStyle(
                'CustomNormal',
                parent=styles['Normal'],
                fontSize=11,
                spaceAfter=12,
                leading=14,
                fontName='Helvetica'
            )

            style_code = ParagraphStyle(
                'Code',
                parent=styles['Normal'],
                fontSize=10,
                fontName='Courier',
                leftIndent=20,
                backgroundColor='#f8f8f8',
                borderWidth=1,
                borderColor='#dddddd',
                spaceAfter=12,
                spaceBefore=6,
                leading=12
            )

            style_title = ParagraphStyle(
                'CustomTitle',
                parent=styles['Heading1'],
                fontSize=16,
                spaceAfter=20,
                alignment=1,
                fontName='Helvetica-Bold'
            )

            story = []

            # Traiter le contenu
            if "=== PAGE" in text_content:
                pages = text_content.split("===")
                for page_content in pages:
                    if page_content.strip() and "PAGE" in page_content:
                        lines = page_content.split('\n')
                        page_title = lines[0].strip()

                        if page_title:
                            story.append(Paragraph(self.clean_text_for_pdf(page_title), style_title))
                            story.append(Spacer(1, 12))

                        content = '\n'.join(lines[1:]).strip()
                        paragraphs = content.split('\n\n')

                        for paragraph in paragraphs:
                            if paragraph.strip():
                                if self.is_code_block(paragraph):
                                    story.append(Preformatted(paragraph, style_code))
                                else:
                                    clean_paragraph = self.clean_text_for_pdf(paragraph)
                                    story.append(Paragraph(clean_paragraph, style_normal))
                                story.append(Spacer(1, 6))

            doc.build(story)
            logger.info(f"PDF créé avec succès: {output_path}")
            return True

        except ImportError:
            logger.error("ReportLab n'est pas installé.")
            return False
        except Exception as e:
            logger.error(f"Erreur lors de la création du PDF: {e}")
            return False

    def extract_text_from_pdf(self, pdf_path: str) -> List[str]:
        """Extrait le texte du PDF"""
        try:
            doc = fitz.open(pdf_path)
            pages_text = []

            for page_num in range(len(doc)):
                page = doc.load_page(page_num)
                text = page.get_text("text")
                pages_text.append(text)
                logger.info(f"Page {page_num + 1} extraite")

            doc.close()
            return pages_text

        except Exception as e:
            logger.error(f"Erreur lors de l'extraction du PDF: {e}")
            return []

    def translate_pdf(self, input_path: str, output_path: str, output_format: str = 'txt') -> bool:
        """Traduit un PDF avec Claude"""
        logger.info(f"Début de la traduction avec Claude API: {input_path}")

        pages_text = self.extract_text_from_pdf(input_path)
        if not pages_text:
            logger.error("Impossible d'extraire le texte du PDF")
            return False

        translated_pages = []
        total_paragraphs = sum(len(page.split('\n\n')) for page in pages_text)
        processed_paragraphs = 0

        for i, page_text in enumerate(pages_text):
            logger.info(f"Traduction de la page {i + 1}/{len(pages_text)} avec Claude")

            # Context pour Claude
            context = f"Ce texte fait partie d'un document technique (page {i+1}). "
            if "java" in page_text.lower():
                context += "Il s'agit d'un document sur Java/programmation."

            paragraphs = page_text.split('\n\n')
            translated_paragraphs = []

            for paragraph in paragraphs:
                processed_paragraphs += 1
                if paragraph.strip():
                    logger.info(f"Traduction paragraphe {processed_paragraphs}/{total_paragraphs}")
                    translated_paragraph = self.translate_with_claude(paragraph, context)
                    translated_paragraphs.append(translated_paragraph)
                else:
                    translated_paragraphs.append(paragraph)

            translated_page = '\n\n'.join(translated_paragraphs)
            translated_pages.append(translated_page)

        # Sauvegarder
        try:
            full_content = ""
            for i, page in enumerate(translated_pages):
                full_content += f"=== PAGE {i + 1} ===\n\n"
                full_content += page
                full_content += f"\n\n{'='*50}\n\n"

            if output_format.lower() == 'pdf':
                success = self.create_pdf_from_text(full_content, output_path)
            else:
                with open(output_path, 'w', encoding='utf-8') as f:
                    f.write(full_content)
                success = True

            if success:
                logger.info(f"Traduction Claude sauvegardée: {output_path}")
                return True
            else:
                return False

        except Exception as e:
            logger.error(f"Erreur lors de la sauvegarde: {e}")
            return False

def main():
    parser = argparse.ArgumentParser(description="Traducteur PDF avec API Claude")
    parser.add_argument("input", help="Fichier PDF d'entrée")
    parser.add_argument("-o", "--output", help="Fichier de sortie")
    parser.add_argument("-s", "--source", default="auto", help="Langue source (défaut: auto)")
    parser.add_argument("-t", "--target", default="fr", help="Langue cible (défaut: fr)")
    parser.add_argument("-f", "--format", choices=['txt', 'pdf'], default='txt',
                        help="Format de sortie: txt ou pdf (défaut: txt)")
    parser.add_argument("-k", "--api-key", help="Clé API Claude (ou utilisez la variable d'environnement ANTHROPIC_API_KEY)")

    args = parser.parse_args()

    if not os.path.exists(args.input):
        print(f"Erreur: Le fichier {args.input} n'existe pas")
        return

    # Obtenir la clé API
    api_key = args.api_key or os.getenv('ANTHROPIC_API_KEY')
    if not api_key:
        print("❌ Erreur: Clé API Claude manquante")
        print("Utilisez -k YOUR_API_KEY ou définissez ANTHROPIC_API_KEY")
        return

    if not args.output:
        base_name = os.path.splitext(args.input)[0]
        extension = '.pdf' if args.format == 'pdf' else '.txt'
        args.output = f"{base_name}_claude{extension}"

    translator = ClaudePDFTranslator(api_key, args.source, args.target)
    success = translator.translate_pdf(args.input, args.output, args.format)

    if success:
        print(f"✅ Traduction Claude terminée: {args.output}")
    else:
        print("❌ Erreur lors de la traduction")

if __name__ == "__main__":
    main()