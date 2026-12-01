// Igual ao original (cc-commerce-studio/features/products/validations/product.schema.ts), menos brand_id.
import { z } from 'zod';

const productStatusSchema = z.enum(['draft', 'active', 'archived']);

export const productSchema = z.object({
  name: z.string().trim().min(3, 'O nome deve possuir no mínimo 3 caracteres.').max(150, 'O nome deve possuir no máximo 150 caracteres.'),
  description: z.string().trim().max(500, 'A descrição deve possuir no máximo 500 caracteres.').optional(),
  status: productStatusSchema.default('draft'),
});

// Edição parcial: sem .default(). No zod 4, .partial() aplica o default de campos
// ausentes, e editar só nome/descrição voltaria um produto ativo para 'draft'.
export const productUpdateSchema = productSchema.extend({ status: productStatusSchema }).partial();

export type ProductSchema = z.infer<typeof productSchema>;
